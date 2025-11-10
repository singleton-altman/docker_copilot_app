import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:docker_copilot_app/controller/dc_service.dart';
import 'package:docker_copilot_app/model/dc_update_model.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_config.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/model/dc_imgae_list_model.dart';
import 'package:docker_copilot_app/model/dc_version_info.dart';
import 'package:docker_copilot_app/utils/shared_preferences.dart';
import 'package:docker_copilot_app/utils/logger.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';

class DcController extends GetxService {
  static const hostKey = 'dc_config_key';
  static const securityKey = 'dc_config_value';
  static const logoKey = 'dc_logo_path';
  final config = Rx<DcConfig?>(null);

  final service = Get.put(DcService());

  final version = Rx<DcVersionInfo?>(null);

  final containers = <DcContainerListModel>[].obs;

  final imageList = <DcImgaeListModel>[].obs;

  final backupList = <String>[].obs;

  final updateTasks = <DcUpdateModel>[].obs;

  final selectedLogoPath = 'assets/images/icon-1024.png'.obs;

  Timer? progressTimer;

  bool get containerHaveUpdate =>
      containers.firstWhereOrNull((el) => el.haveUpdate) != null;

  final msUpdateAlertSwitch = false.obs;

  final channel = const MethodChannel('com.mediasaber.dockerCopilot/native');

  final isLoginSuccess = false.obs;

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
    getTasksProgress();
  }

  @override
  void onInit() {
    super.onInit();
    // 加载 logo 选择
    final logo = appPreferences.getString(logoKey);
    if (logo != null) {
      selectedLogoPath.value = logo;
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
    msUpdateAlertSwitch.value =
        appPreferences.getBool('key_ms_update_alert') ?? false;
    return true;
  }

  switchMSUpdateAlert(bool value) {
    msUpdateAlertSwitch.value = value;
    appPreferences.setBool('key_ms_update_alert', msUpdateAlertSwitch.value);
  }

  Future<DcConfig?> getDcConfig() async {
    final host = appPreferences.getString(DcController.hostKey);
    final securityKey = appPreferences.getString(DcController.securityKey);
    log.d("appPreferences=$appPreferences, host=$host, password=$securityKey");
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
    final info = DcConfig(host: host, securityKey: securityKey);
    config.value = info;
    appPreferences.setString(DcController.hostKey, host);
    appPreferences.setString(DcController.securityKey, securityKey);
    isLoginSuccess.value = true;
    service.cookie = result.jwt!;
    if (Platform.isIOS) {
      await channel.invokeMethod("kReloadToken", {
        "server": host,
        "token": result.jwt,
      });
    }
    return result;
  }

  deleteDcConfig() async {
    appPreferences.remove(DcController.hostKey);
    appPreferences.remove(DcController.securityKey);
    isLoginSuccess.value = false;
    config.value = null;
  }

  getVersion() async {
    version.value = await service.getVersionInfo();
    return version.value;
  }

  getContainers() async {
    final result = await service.getContainerList();
    result.sort(
        (a, b) => (b.haveUpdate ? 1 : -1).compareTo(a.haveUpdate ? 1 : -1));
    containers.value = result;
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
      EasyLoading.showSuccess('清理中...');
      getImageList();
      EasyLoading.showSuccess('清理完成');
    } catch (e) {
      EasyLoading.showError('删除失败: $e');
    }
  }

  getBackupList() async {
    final result = await service.getBackupList() ?? [];
    log.d(result.runtimeType);
    backupList.value = result.map((el) => el.toString()).toList();
  }

  createBackup() async {
    EasyLoading.show();
    try {
      final result = await service.backupContainer();
      getBackupList();
      EasyLoading.showSuccess('Yaml备份成功');
      return result;
    } catch (e) {
      EasyLoading.showError('Yaml备份失败: $e');
    }
    return;
  }

  createBackup2compose() async {
    EasyLoading.show();
    try {
      final result = await service.backupContainer2compose();
      getBackupList();
      EasyLoading.showSuccess('Compose备份成功');
      return result;
    } catch (e) {
      EasyLoading.showError('Compose备份失败: $e');
    }
    return;
  }

  deleteBackup({required String filename}) async {
    EasyLoading.show();
    try {
      await service.deleteBackupV2(filename: filename);
      getBackupList();
      EasyLoading.showSuccess('备份$filename已删除');
    } catch (e) {
      EasyLoading.showError('备份$filename删除失败: $e');
    }
    return;
  }

  restoreBackup(String id) async {
    EasyLoading.show();
    try {
      final result = await service.restoreBackup(id);
      getBackupList();
      EasyLoading.showSuccess('备份$id已恢复');
      return result;
    } catch (e) {
      EasyLoading.showError('备份$id恢复失败: $e');
    }
    return;
  }

  deleteImage(String id, {bool? forcus}) async {
    EasyLoading.show();
    try {
      final result = await service.deleteImage(id, force: forcus ?? false);
      getImageList();
      EasyLoading.showSuccess('删除成功');
      return result;
    } catch (e) {
      EasyLoading.showError('删除失败: $e');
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
    getContainers();
    return;
  }

  Future<String> renameContainer(String id, String name) async {
    return await service.renameContainer(id, name);
  }

  Future<String> stopContainer(String id) async {
    EasyLoading.show();
    final result = await service.stopContainer(id);
    getContainers();
    EasyLoading.showSuccess(result);
    return result;
  }

  Future<String> startContainer(String id) async {
    EasyLoading.show();
    final result = await service.startContainer(id);
    getContainers();
    EasyLoading.showSuccess(result);
    return result;
  }

  Future<String> restartContainer(String id) async {
    EasyLoading.show();
    final result = await service.restartContainer(id);
    getContainers();
    EasyLoading.showSuccess(result);
    return result;
  }

  getTasksProgress() async {
    progressTimer?.cancel();
    progressTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      for (var task in updateTasks) {
        if (task.progress == 100 || task.isDone) {
          continue;
        }
        final result = await service.progress(task.id);
        if (task.progress > result.percentage) {
          return;
        }
        task.progress = result.percentage;
        task.content = result.detailMsg;
        task.isDone = result.isDone;
        updateTasks.refresh();
        if (Platform.isIOS) {
          await channel.invokeMethod("kUpdateProgress", {
            "name": task.containerName,
            "content": task.content,
            "progress": task.progress,
            "isDone": task.isDone,
          });
        }
        if (task.isDone) {
          getContainers();
        }
      }
    });
  }

  // Method to clear completed update tasks
  void clearCompletedUpdateTasks() {
    updateTasks.removeWhere((task) => task.isDone);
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
      appPreferences.setString(logoKey, logoPath);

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
