import 'package:docker_copilot_app/routes.dart';
import 'package:docker_copilot_app/themes.dart';
import 'package:docker_copilot_app/utils/shared_preferences.dart';
import 'package:docker_copilot_app/view/welcome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // Add this line
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import ThemeController

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
      // final appController = Get.put(AppController());
  await setupSharedPreferences();
  // await appController.themeController.setupTheme();
  final theme = await SharedPreferences.getInstance();
  var savedThemeMode = theme.getInt('themeMode');
  var themeMode = ThemeMode.system;
  if (savedThemeMode != null) {
    themeMode = ThemeMode.values[savedThemeMode];
  } else {
    themeMode = ThemeMode.system;
  }
  } catch (e) {
    print('11111error: $e');
  }
  // 初始化主题
  runApp(GetMaterialApp(
    // initialBinding: AppBindings(), // 这里才注入 DcController
    theme: lightTheme,
    darkTheme: darkTheme,
    themeMode: themeMode, // 使用主题控制器的值
    title: 'DCPilot',
    getPages: routes,
    builder: EasyLoading.init(),
    home: const Welcome(),
    // Add localization support
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [
      Locale('en', ''), // English, no country code
      Locale('zh', ''), // Chinese, no country code
    ],
  ));
}
