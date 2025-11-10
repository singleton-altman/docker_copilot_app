import 'package:get/get.dart';
import 'package:docker_copilot_app/utils/shared_preferences.dart';
import 'package:flutter/material.dart';

// 创建一个全局的主题模式控制器
class ThemeController extends GetxController {
  final themeMode = ThemeMode.system.obs;

  Future<void> setupTheme() async {
    final savedThemeMode = appPreferences.getInt('themeMode');
    if (savedThemeMode != null) {
      themeMode.value = ThemeMode.values[savedThemeMode];
    }
  }

  // 切换主题模式
  void changeThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    // 保存到本地存储
    appPreferences.setInt('themeMode', mode.index);
    Get.changeThemeMode(mode);
  }
}
