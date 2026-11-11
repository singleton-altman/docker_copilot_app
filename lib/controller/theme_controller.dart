import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ThemeController extends GetxController {
  final _box = Hive.box('appPrefrences');
  final themeMode = ThemeMode.system.obs;

  ThemeController() {
    final saved = _box.get('themeMode');
    if (saved is int && saved >= 0 && saved < ThemeMode.values.length) {
      themeMode.value = ThemeMode.values[saved];
    }
  }

  void changeThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    _box.put('themeMode', mode.index);
    Get.changeThemeMode(mode);
  }
}
