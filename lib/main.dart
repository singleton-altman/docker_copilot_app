import 'package:docker_copilot_app/controller/app_controller.dart';
import 'package:docker_copilot_app/routes.dart';
import 'package:docker_copilot_app/themes.dart';
import 'package:docker_copilot_app/view/welcome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // Add this line
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart'; // Import ThemeController
import 'package:docker_copilot_app/app_binding.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appController = Get.put(AppController());
  await appController.setupHiveBox();
  await appController.themeController.setupTheme();
  // 初始化主题
  runApp(GetMaterialApp(
    initialBinding: AppBindings(), // 这里才注入 DcController
    theme: lightTheme,
    darkTheme: darkTheme,
    themeMode: appController.themeController.themeMode.value, // 使用主题控制器的值
    title: 'Docker Copilot',
    getPages: routes,
    home: const Welcome(),
    builder: EasyLoading.init(),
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
