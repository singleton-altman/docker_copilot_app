import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/material.dart';

// 创建一个全局的主题模式控制器
class ThemeController extends GetxController {
  final _box = Hive.box('appPrefrences');
  final themeMode = ThemeMode.system.obs;

  Future<void> setupTheme() async {
    final savedThemeMode = _box.get('themeMode');
    if (savedThemeMode != null) {
      themeMode.value = ThemeMode.values[savedThemeMode];
    }
  }

  // 切换主题模式
  void changeThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    // 保存到本地存储
    _box.put('themeMode', mode.index);
    Get.changeThemeMode(mode);
  }
}
