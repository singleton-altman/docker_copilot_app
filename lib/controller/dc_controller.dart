import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

import 'package:docker_copilot_app/controller/dc_service.dart';
import 'package:docker_copilot_app/model/dc_update_model.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_config.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/model/dc_imgae_list_model.dart';
import 'package:docker_copilot_app/model/dc_version_info.dart';
import 'package:docker_copilot_app/utils/hive.dart';
import 'package:docker_copilot_app/utils/logger.dart';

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

  final selectedLogoPath = 'assets/logo/icon/DockerCopilotlogo.png'.obs;

  Timer? progressTimer;

  bool get containerHaveUpdate =>
      containers.firstWhereOrNull((el) => el.haveUpdate) != null;

  final msUpdateAlertSwitch = false.obs;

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
  }

  Future<void> start() async {
    final info = await getDcConfig();
    if (info == null) {
      return;
    }
    config.value = info;
    final auth = await this.auth(info.host, info.securityKey, autoLogin: true);
    if (auth == null) {
      return;
    }
    await getVersion();
    msUpdateAlertSwitch.value = appPrefrences.get(
      'key_ms_update_alert',
      defaultValue: false,
    );
    return;
  }

  switchMSUpdateAlert(bool value) {
    msUpdateAlertSwitch.value = value;
    appPrefrences.put('key_ms_update_alert', msUpdateAlertSwitch.value);
  }

  Future<DcConfig?> getDcConfig() async {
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
      EasyLoading.showError('登录失败');
      return;
    }
    if (!autoLogin) {
      final info = DcConfig(host: host, securityKey: securityKey);
      config.value = info;
      appPrefrences.put(DcController.hostKey, host);
      appPrefrences.put(DcController.securityKey, securityKey);
    }
    EasyLoading.showSuccess('登录成功');
    service.cookie = result.jwt!;
    final nativeResult = await channel.invokeMethod("kReloadToken", {
      "server": host,
      "token": result.jwt,
    });
    print(nativeResult); //
    return result;
  }

  deleteDcConfig() async {
    appPrefrences.delete(DcController.hostKey);
    appPrefrences.delete(DcController.securityKey);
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
    final result = await service.backupContainer();
    getBackupList();
    EasyLoading.showSuccess('Yaml备份成功');
    return result;
  }

  createBackup2compose() async {
    EasyLoading.show();
    final result = await service.backupContainer2compose();
    getBackupList();
    EasyLoading.showSuccess('Compose备份成功');
    return result;
  }

  deleteBackup(String id) async {
    EasyLoading.show();
    await service.deleteBackup(id);
    getBackupList();
    EasyLoading.showSuccess('备份$id已删除');
  }

  restoreBackup(String id) async {
    EasyLoading.show();
    final result = await service.restoreBackup(id);
    EasyLoading.showSuccess('备份$id已恢复');
    return result;
  }

  deleteImage(String id, {bool? forcus}) async {
    EasyLoading.show();
    try {
      final result = await service.deleteImage(id, force: forcus ?? false);
      if (result?.code == 200) {
        EasyLoading.showSuccess('删除成功');
        getImageList();
      } else {
        EasyLoading.showError('删除失败: ${result?.msg}');
      }
    } catch (e) {
      EasyLoading.showError('删除失败: $e');
    }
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
        channel.invokeMethod(
          "kUpdateProgress",
          {
            "id": task.id,
            "progress": task.progress,
            "content": task.content,
            "isDone": task.isDone,
            "name": task.containerName,
          },
        );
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
    try {
      // 保存新的logo路径
      selectedLogoPath.value = logoPath;
      appPrefrences.put(logoKey, logoPath);
      
      // 获取应用文档目录
      final appDir = await getApplicationDocumentsDirectory();
      final iconDir = Directory(path.join(appDir.path, 'icons'));
      if (!await iconDir.exists()) {
        await iconDir.create(recursive: true);
      }
      
      // 从 asset 加载图标数据
      final ByteData data = await rootBundle.load(logoPath);
      final List<int> bytes = data.buffer.asUint8List();
      
      // 将图标数据写入应用目录下的文件
      final newIconPath = path.join(iconDir.path, 'app_icon.png');
      final newIconFile = File(newIconPath);
      await newIconFile.writeAsBytes(bytes);
      
      // 通过原生通道更新图标
      final result = await channel.invokeMethod('updateAppIcon', {
        'iconPath': newIconPath,
      });
      
      if (result == true) {
        Get.snackbar(
          '提示',
          '图标已更新，请重启应用以查看效果',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        throw Exception('更新图标失败');
      }
    } catch (e) {
      Get.snackbar(
        '错误',
        '更新图标失败: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
