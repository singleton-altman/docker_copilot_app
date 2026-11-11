import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:docker_copilot_app/controller/dc_service.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/core/notifications/notification_service.dart';
import 'package:docker_copilot_app/core/session/hive_key_value_store.dart';
import 'package:docker_copilot_app/core/session/flutter_secure_secret_store.dart';
import 'package:docker_copilot_app/core/session/config_export.dart';
import 'package:docker_copilot_app/core/session/server_profile.dart';
import 'package:docker_copilot_app/core/session/server_store.dart';
import 'package:docker_copilot_app/core/session/watched_containers.dart';
import 'package:docker_copilot_app/core/tasks/compose_task_coordinator.dart';
import 'package:docker_copilot_app/core/tasks/compose_task_api.dart';
import 'package:docker_copilot_app/core/widget/widget_publisher.dart';
import 'package:docker_copilot_app/core/widget/widget_snapshot.dart';
import 'package:docker_copilot_app/model/dc_update_model.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_config.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/model/dc_imgae_list_model.dart';
import 'package:docker_copilot_app/model/dc_version_info.dart';
import 'package:docker_copilot_app/utils/hive.dart';
import 'package:docker_copilot_app/utils/logger.dart';
import 'package:docker_copilot_app/utils/server_mask.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';

class DcController extends GetxService {
  static const hostKey = 'dc_config_key';
  static const securityKey = 'dc_config_value';
  static const logoKey = 'dc_logo_path';
  final config = Rx<DcConfig?>(null);

  final service = Get.put(DcService());
  late final composeTasks = ComposeTaskCoordinator(
    DcServiceComposeTaskApi(service),
    onTerminal: (job) {
      if (!updateNotificationsEnabled.value) return;
      NotificationService.instance.showComposeResult(
        filename: job.filename,
        action: job.action,
        success: job.status == 'succeeded',
        message: job.result?.output ?? job.status,
      );
    },
  );
  final serverStore = ServerStore(
    HiveKeyValueStore(appPrefrences),
    FlutterSecureSecretStore(),
  );
  final servers = <ServerProfile>[].obs;
  final activeServer = Rx<ServerProfile?>(null);

  final version = Rx<DcVersionInfo?>(null);

  final containers = <DcContainerListModel>[].obs;

  final imageList = <DcImgaeListModel>[].obs;

  final backupList = <String>[].obs;
  final lastSuccessfulAt = Rx<DateTime?>(null);
  final lastErrorMessage = ''.obs;

  final updateTasks = <DcUpdateModel>[].obs;
  final updateRecords = <DcContainerUpdateRecordModel>[].obs;
  final watchedContainers = <String>{}.obs;
  final watchedNames = <String, String>{}.obs;
  final ignoredContainers = <String>{}.obs;

  final selectedLogoPath = 'assets/logo/icon/DockerCopilotlogo.png'.obs;

  Timer? progressTimer;
  Timer? _taskPersistTimer;

  bool get containerHaveUpdate =>
      containers.firstWhereOrNull((el) => el.haveUpdate) != null;

  final msUpdateAlertSwitch = false.obs;
  final updateNotificationsEnabled = true.obs;

  final channel = const MethodChannel('com.mediasaber.dockerCopilot/native');
  @override
  onReady() {
    super.onReady();
    channel.setMethodCallHandler((argument) {
      if (argument.method == 'route') {
        final data = argument.arguments as Map<dynamic, dynamic>;
        final path = data['path']!;
        Get.toNamed(path.split("//").last);
      }
      return Future.value(null);
    });
    NotificationService.instance.init();
    getTasksProgress();
  }

  @override
  void onInit() {
    super.onInit();
    // 加载 logo 选择
    final logo = appPrefrences.get(logoKey);
    if (logo != null && logo is String) {
      selectedLogoPath.value = logo;
    }
    final notificationsEnabled = appPrefrences.get(
      'key_container_update_notifications',
      defaultValue: true,
    );
    updateNotificationsEnabled.value =
        notificationsEnabled is bool ? notificationsEnabled : true;
    _loadServers();
  }

  Future<void> _loadServers() async {
    final profiles = await serverStore.loadAll();
    servers.assignAll(profiles);
    final active = await serverStore.active();
    activeServer.value = active;
    if (active != null) {
      config.value = DcConfig(
        host: active.host,
        securityKey: active.securityKey,
      );
      loadContainerPreferences();
      loadUpdateTasks();
    }
  }

  Future<bool> start() async {
    final info = await getDcConfig();
    if (info == null) {
      return false;
    }
    config.value = info;
    final auth = await this.auth(info.host, info.securityKey, autoLogin: true);
    if (auth == null) {
      return false;
    }
    await getVersion();
    msUpdateAlertSwitch.value = appPrefrences.get(
      'key_ms_update_alert',
      defaultValue: false,
    );
    return true;
  }

  switchMSUpdateAlert(bool value) {
    msUpdateAlertSwitch.value = value;
    appPrefrences.put('key_ms_update_alert', msUpdateAlertSwitch.value);
  }

  void switchUpdateNotifications(bool value) {
    updateNotificationsEnabled.value = value;
    appPrefrences.put('key_container_update_notifications', value);
  }

  Future<DcConfig?> getDcConfig() async {
    final active = activeServer.value ?? await serverStore.active();
    if (active != null) {
      activeServer.value = active;
      return DcConfig(
        host: active.host,
        securityKey: active.securityKey,
      );
    }

    final host = appPrefrences.get(DcController.hostKey);
    final securityKey = appPrefrences.get(DcController.securityKey);
    if (host == null || securityKey == null) {
      return null;
    } else {
      return DcConfig(
        host: host,
        securityKey: securityKey,
      );
    }
  }

  auth(String host, String securityKey, {bool autoLogin = false}) async {
    final result = await service.login(host, securityKey);
    if (result.jwt == null) {
      throw Exception('登录失败');
    }
    resetData();
    final profile = await serverStore.upsert(
      host: host,
      securityKey: securityKey,
    );
    servers.assignAll(await serverStore.loadAll());
    activeServer.value = profile;
    config.value = DcConfig(
      host: profile.host,
      securityKey: profile.securityKey,
    );
    loadContainerPreferences();
    loadUpdateTasks();
    DialogUtils.showSuccessSnackbar('提示', '登录成功');
    service.cookie = result.jwt!;
    if (Platform.isIOS) {
      await channel.invokeMethod("kReloadToken", {
        "server": profile.host,
        "token": result.jwt,
      });
    }
    return result;
  }

  deleteDcConfig() async {
    final active = activeServer.value ?? await serverStore.active();
    if (active != null) {
      await removeServer(active.id);
    } else {
      await serverStore.clearActive();
      resetData();
      config.value = null;
      service.cookie = '';
    }
  }

  /// 只清除当前会话，不删除服务器配置。Token 失效时使用。
  void clearSession() {
    service.cookie = '';
    config.value = null;
    resetData();
  }

  /// 注销：保留服务器列表，但清除当前激活指针，避免重启后自动登录。
  Future<void> logout() async {
    await serverStore.clearActive();
    activeServer.value = null;
    clearSession();
  }

  void resetData() {
    _taskPersistTimer?.cancel();
    containers.clear();
    imageList.clear();
    backupList.clear();
    lastSuccessfulAt.value = null;
    lastErrorMessage.value = '';
    updateTasks.clear();
    updateRecords.clear();
    watchedContainers.clear();
    watchedNames.clear();
    ignoredContainers.clear();
    version.value = null;
    composeTasks.reset();
  }

  String get _updateTasksKey =>
      'dc_update_tasks_${activeServer.value?.id ?? 'default'}';

  void loadUpdateTasks() {
    final raw = appPrefrences.get(_updateTasksKey);
    if (raw is! String || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      updateTasks.assignAll(
        decoded
            .whereType<Map>()
            .map(
              (item) => DcUpdateModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList(),
      );
    } catch (_) {
      // 损坏的本地任务不阻塞启动，服务端历史仍可查询。
    }
  }

  void _schedulePersistTasks() {
    _taskPersistTimer?.cancel();
    _taskPersistTimer = Timer(const Duration(milliseconds: 500), () async {
      await appPrefrences.put(
        _updateTasksKey,
        jsonEncode(updateTasks.map((task) => task.toJson()).toList()),
      );
    });
  }

  String get _watchStoreKey =>
      'dc_watched_${activeServer.value?.id ?? 'default'}';

  String get _ignoreStoreKey =>
      'dc_ignored_${activeServer.value?.id ?? 'default'}';

  void loadContainerPreferences() {
    final watched = decodeWatchedContainers(appPrefrences.get(_watchStoreKey));
    watchedContainers.assignAll(watched.ids);
    watchedNames.assignAll(watched.names);
    final ignored = appPrefrences.get(_ignoreStoreKey);
    ignoredContainers.assignAll(
      ignored is List ? ignored.map((item) => '$item') : const <String>[],
    );
  }

  bool isContainerWatched(String id, {String? name}) {
    if (watchedContainers.contains(id)) return true;
    return name != null && watchedNames.values.any((value) => value == name);
  }

  bool isContainerUpdateIgnored(String id) => ignoredContainers.contains(id);

  Future<void> toggleContainerWatch(String id, {String? name}) async {
    String? matchedId = watchedContainers.contains(id) ? id : null;
    if (matchedId == null && name != null) {
      for (final entry in watchedNames.entries) {
        if (entry.value == name) {
          matchedId = entry.key;
          break;
        }
      }
    }
    if (matchedId != null) {
      watchedContainers.remove(matchedId);
      watchedNames.remove(matchedId);
    } else {
      watchedContainers.add(id);
      if (name != null && name.trim().isNotEmpty) {
        watchedNames[id] = name.trim();
      }
    }
    await _persistWatchedContainers();
  }

  Future<void> _persistWatchedContainers() {
    return appPrefrences.put(
      _watchStoreKey,
      encodeWatchedContainers(watchedContainers, watchedNames),
    );
  }

  Future<void> _reconcileWatchedContainers(
    List<DcContainerListModel> current,
  ) async {
    final byId = {for (final item in current) item.id: item};
    final byName = {for (final item in current) item.name: item};
    final nextIds = <String>[];
    final nextNames = <String, String>{};
    var changed = false;

    for (final id in watchedContainers) {
      final storedName = watchedNames[id];
      var match = byId[id];
      if (match == null && storedName != null) {
        match = byName[storedName];
      }
      if (match == null) {
        if (!nextIds.contains(id)) nextIds.add(id);
        if (storedName != null) nextNames[id] = storedName;
        continue;
      }
      if (!nextIds.contains(match.id)) nextIds.add(match.id);
      nextNames[match.id] = match.name;
      if (match.id != id || storedName != match.name) changed = true;
    }

    if (!changed) return;
    watchedContainers.assignAll(nextIds);
    watchedNames.assignAll(nextNames);
    await _persistWatchedContainers();
  }

  Future<void> toggleContainerIgnore(String id) async {
    if (!ignoredContainers.add(id)) {
      ignoredContainers.remove(id);
    }
    await appPrefrences.put(_ignoreStoreKey, ignoredContainers.toList());
  }

  Future<bool> switchServer(String id) async {
    final profile = await serverStore.setActive(id);
    if (profile == null) {
      return false;
    }
    activeServer.value = profile;
    config.value = DcConfig(
      host: profile.host,
      securityKey: profile.securityKey,
    );
    service.cookie = '';
    resetData();
    try {
      await auth(profile.host, profile.securityKey, autoLogin: true);
      await getVersion();
      await refreshData();
      return true;
    } catch (_) {
      config.value = null;
      return false;
    }
  }

  Future<ServerProfile> saveServer({
    String? id,
    required String host,
    required String securityKey,
    String? name,
  }) async {
    final profile = await serverStore.upsert(
      id: id,
      host: host,
      securityKey: securityKey,
      name: name,
    );
    servers.assignAll(await serverStore.loadAll());
    if (activeServer.value?.id == profile.id || activeServer.value == null) {
      activeServer.value = profile;
      config.value = DcConfig(
        host: profile.host,
        securityKey: profile.securityKey,
      );
    }
    return profile;
  }

  Future<({int success, int requiresCredentials})> importServers(
    List<ImportedServer> items,
  ) async {
    var success = 0;
    var requiresCredentials = 0;
    for (final item in items) {
      try {
        final profile = await serverStore.importProfile(
          id: item.idV2,
          host: item.server,
          name: item.displayName,
          avatarPath: item.avatarPath,
        );
        if (profile.securityKey.isEmpty) requiresCredentials++;
        success++;
      } catch (_) {
        // 单条失败不阻断其余配置。
      }
    }
    servers.assignAll(await serverStore.loadAll());
    if (activeServer.value == null) {
      final active = await serverStore.active();
      activeServer.value = active;
      if (active != null) {
        config.value = DcConfig(
          host: active.host,
          securityKey: active.securityKey,
        );
      }
    }
    return (success: success, requiresCredentials: requiresCredentials);
  }

  Future<void> setServerAvatar(String id, String path) async {
    await serverStore.updateAvatar(id, path);
    servers.assignAll(await serverStore.loadAll());
  }

  Future<void> removeServer(String id) async {
    final wasActive = activeServer.value?.id == id;
    await serverStore.remove(id);
    servers.assignAll(await serverStore.loadAll());
    if (!wasActive) return;

    final next = servers.isEmpty ? null : servers.first;
    if (next != null) {
      await serverStore.setActive(next.id);
    }
    activeServer.value = next;
    resetData();
    service.cookie = '';
    config.value = next == null
        ? null
        : DcConfig(host: next.host, securityKey: next.securityKey);
    if (next == null) return;
    try {
      await auth(next.host, next.securityKey, autoLogin: true);
      await getVersion();
      await refreshData();
    } catch (_) {
      config.value = null;
    }
  }

  Future<void> refreshData() async {
    try {
      await getContainers();
    } catch (_) {}
    try {
      await getImageList();
    } catch (_) {}
    try {
      await getBackupList();
    } catch (_) {}
  }

  getVersion() async {
    version.value = await service.getVersionInfo();
    return version.value;
  }

  getContainers() async {
    try {
      final result = await service.getContainerList();
      result.sort(
          (a, b) => (b.haveUpdate ? 1 : -1).compareTo(a.haveUpdate ? 1 : -1));
      containers.value = result;
      await _reconcileWatchedContainers(result);
      lastSuccessfulAt.value = DateTime.now();
      lastErrorMessage.value = '';
      unawaited(WidgetPublisher.publish(_widgetSnapshot(reachable: true)));
    } on ApiException catch (e) {
      lastErrorMessage.value = e.message;
      unawaited(
        WidgetPublisher.publish(
          _widgetSnapshot(reachable: false, error: e.message),
        ),
      );
      rethrow;
    } catch (_) {
      lastErrorMessage.value = '刷新容器失败';
      unawaited(
        WidgetPublisher.publish(
          _widgetSnapshot(reachable: false, error: '刷新容器失败'),
        ),
      );
      rethrow;
    }
  }

  WidgetSnapshot _widgetSnapshot({
    required bool reachable,
    String? error,
  }) {
    final updateItems = containers
        .where(
          (item) => item.haveUpdate && !isContainerUpdateIgnored(item.id),
        )
        .take(3)
        .map(
          (item) => {
            'name': item.name,
            'image': item.usingImage,
          },
        )
        .toList();
    final watchedItems = <Map<String, Object>>[];
    for (final id in watchedContainers) {
      final name = watchedNames[id];
      var item = containers.firstWhereOrNull((entry) => entry.id == id);
      item ??= name == null
          ? null
          : containers.firstWhereOrNull((entry) => entry.name == name);
      if (item == null) continue;
      watchedItems.add({
        'name': item.name,
        'isRunning': item.status.toLowerCase().contains('running'),
      });
    }

    return WidgetSnapshot(
      serverName: maskServerHost(activeServer.value?.host ?? ''),
      serverVersion: version.value?.version ?? '',
      containerCount: containers.length,
      runningCount: containers
          .where((item) => item.status.toLowerCase().contains('running'))
          .length,
      updateCount: containers
          .where(
            (item) => item.haveUpdate && !isContainerUpdateIgnored(item.id),
          )
          .length,
      imageCount: imageList.length,
      backupCount: backupList.length,
      updateContainers: updateItems,
      watchedContainers: watchedItems,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      lastSuccessfulAt: lastSuccessfulAt.value?.millisecondsSinceEpoch,
      isReachable: reachable,
      errorMessage: error,
    );
  }

  Future<List<DcContainerStatsModel>> getContainerStats() {
    return service.getContainerStats();
  }

  Future<DcContainerStatsModel?> getContainerStatsFor(String id) async {
    final list = await service.getContainerStats();
    for (final item in list) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<DcContainerLogsModel> getContainerLogs(
    String id, {
    int tail = 300,
    bool timestamps = false,
  }) {
    return service.getContainerLogs(
      id,
      tail: tail,
      timestamps: timestamps,
    );
  }

  Future<String> cancelContainerUpdate(String name) {
    return service.cancelContainerUpdate(name);
  }

  Future<List<DcContainerUpdateRecordModel>> getContainerUpdates() {
    return service.getContainerUpdates();
  }

  Future<void> loadUpdateRecords() async {
    updateRecords.assignAll(await service.getContainerUpdates());
  }

  getImageList() async {
    var result = await service.getImageList();
    result.sort((a, b) => (b.inUsed ? 1 : -1).compareTo(a.inUsed ? 1 : -1));
    imageList.value = result;
  }

  deleteImages(List<String> ids) async {
    try {
      final result = ids.map((id) => service.deleteImage(id, force: true));
      await Future.wait(result);
      DialogUtils.showSuccessSnackbar('提示', '清理中...');
      getImageList();
      DialogUtils.showSuccessSnackbar('提示', '清理完成');
    } catch (e) {
      DialogUtils.showErrorSnackbar('提示', '删除失败: $e');
    }
  }

  getBackupList() async {
    final result = await service.getBackupList() ?? [];
    log.d(result.runtimeType);
    backupList.value = result.map((el) => el.toString()).toList();
  }

  createBackup() async {
    try {
      final result = await service.backupContainer();
      getBackupList();
      DialogUtils.showSuccessSnackbar('提示', 'Yaml备份成功');
      return result;
    } catch (e) {
      DialogUtils.showErrorSnackbar('提示', 'Yaml备份失败: $e');
    }
    return;
  }

  createBackup2compose() async {
    try {
      final result = await service.backupContainer2compose();
      getBackupList();
      DialogUtils.showSuccessSnackbar('提示', 'Compose备份成功');
      return result;
    } catch (e) {
      DialogUtils.showErrorSnackbar('提示', 'Compose备份失败: $e');
    }
    return;
  }

  deleteBackup({required String filename}) async {
    try {
      await service.deleteBackupV2(filename: filename);
      getBackupList();
      DialogUtils.showSuccessSnackbar('提示', '备份$filename已删除');
    } catch (e) {
      DialogUtils.showErrorSnackbar('提示', '备份$filename删除失败: $e');
    }
    return;
  }

  restoreBackup(String id) async {
    try {
      final result = await service.restoreBackup(id);
      getBackupList();
      DialogUtils.showSuccessSnackbar('提示', '备份$id已恢复');
      return result;
    } catch (e) {
      DialogUtils.showErrorSnackbar('提示', '备份$id恢复失败: $e');
    }
    return;
  }

  deleteImage(String id, {bool? forcus}) async {
    try {
      final result = await service.deleteImage(id, force: forcus ?? false);
      getImageList();
      DialogUtils.showSuccessSnackbar('提示', '删除成功');
      return result;
    } catch (e) {
      DialogUtils.showErrorSnackbar('提示', '删除失败: $e');
    }
    return;
  }

  Future updateContainer(
    String id,
    bool delOld,
    String name,
    String imageNameAndTag,
  ) async {
    final result = await service.updateContainer(id, {
      'containerName': name,
      'delOldContainer': delOld,
      'imageNameAndTag': imageNameAndTag,
    });
    final task = DcUpdateModel(
      containerName: name,
      progress: 0,
      createDate: DateTime.now().microsecondsSinceEpoch,
      id: result,
      content: '',
      isDone: false,
    );
    updateTasks.insert(0, task);
    _schedulePersistTasks();
    getContainers();
    return;
  }

  Future<String> renameContainer(String id, String name) async {
    return await service.renameContainer(id, name);
  }

  Future<String> stopContainer(String id) async {
    final result = await service.stopContainer(id);
    getContainers();
    DialogUtils.showSuccessSnackbar('提示', '停止成功');
    return result;
  }

  Future<String> startContainer(String id) async {
    final result = await service.startContainer(id);
    getContainers();
    DialogUtils.showSuccessSnackbar('提示', '启动成功');
    return result;
  }

  Future<String> restartContainer(String id) async {
    final result = await service.restartContainer(id);
    getContainers();
    DialogUtils.showSuccessSnackbar('提示', '重启成功');
    return result;
  }

  Future<int> batchContainerAction(List<String> ids, String action) async {
    var success = 0;
    for (final id in ids) {
      try {
        switch (action) {
          case 'start':
            await service.startContainer(id);
            break;
          case 'stop':
            await service.stopContainer(id);
            break;
          case 'restart':
            await service.restartContainer(id);
            break;
          default:
            throw ArgumentError('unsupported action: $action');
        }
        success++;
      } catch (_) {
        // 单个容器失败不阻断其余操作，结果由调用方汇总。
      }
    }
    try {
      await getContainers();
    } catch (_) {}
    return success;
  }

  getTasksProgress() async {
    progressTimer?.cancel();
    progressTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      for (var task in updateTasks) {
        if (task.progress == 100 || task.isDone) {
          continue;
        }
        final previousProgress = task.progress;
        final wasDone = task.isDone;
        try {
          final result = await service.progress(task.id);
          if (task.progress > result.percentage) {
            continue;
          }
          task.progress = result.percentage;
          task.content = result.detailMsg;
          task.isDone = result.isDone;
          updateTasks.refresh();
          if (task.isDone || (task.progress - previousProgress).abs() >= 5) {
            _schedulePersistTasks();
          }
          if (Platform.isIOS) {
            await channel.invokeMethod("kUpdateProgress", {
              "name": task.containerName,
              "content": task.content,
              "progress": task.progress,
              "isDone": task.isDone,
            });
          }
          if (task.isDone && !wasDone) {
            if (updateNotificationsEnabled.value) {
              NotificationService.instance.showContainerUpdate(
                containerName: task.containerName,
                success: task.progress >= 100,
                message: task.content,
              );
            }
            await Future.delayed(const Duration(milliseconds: 500));
            getContainers();
            getImageList();
          }
        } catch (_) {
          continue;
        }
      }
    });
  }

  // Method to clear completed update tasks
  void clearCompletedUpdateTasks() {
    updateTasks.removeWhere((task) => task.isDone);
    _schedulePersistTasks();
    // Optionally, show a confirmation message
    // EasyLoading.showInfo('已清除完成的任务');
  }

  Future<void> setLogoPath(String logoPath) async {
    if (!Platform.isIOS) {
      return;
    }
    try {
      // 保存新的logo路径
      selectedLogoPath.value = logoPath;
      appPrefrences.put(logoKey, logoPath);

      // 确定要切换的图标名称
      String iconName;
      if (logoPath.contains('icon-1024.png')) {
        iconName = 'main_icon';
      } else if (logoPath.contains('DockerCopilotlogo.png')) {
        iconName = 'docker_copilot_icon';
      } else {
        // 如果选择的不是预设的图标，可以考虑恢复到默认图标或者不做处理
        iconName = 'AppIcon'; // 'AppIcon' 通常代表默认图标，iOS上设置为nil
      }

      // 通过原生通道更新图标
      final result = await channel.invokeMethod('updateAppIcon', {
        'iconName': iconName,
      });

      if (result == true) {
        DialogUtils.showSuccessSnackbar(
          '提示',
          '图标已更新，请重启应用以查看效果',
        );
      } else {
        throw Exception('更新图标失败');
      }
    } catch (e) {
      DialogUtils.showErrorSnackbar(
        '错误',
        '更新图标失败: $e',
      );
    }
  }
}
