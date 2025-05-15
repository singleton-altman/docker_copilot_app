import 'package:docker_copilot_app/view/dc_backup_screen.dart';
import 'package:docker_copilot_app/view/dc_config_screen.dart';
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart';
import 'package:docker_copilot_app/view/dc_container_screen.dart';
import 'package:docker_copilot_app/view/dc_image_screen.dart';
import 'package:docker_copilot_app/view/dc_login_screen.dart';
import 'package:docker_copilot_app/view/dc_main_screen.dart';
import 'package:docker_copilot_app/view/dc_update_progress_screen.dart';
import 'package:docker_copilot_app/view/welcome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // Add this line
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart'; // Import DcController

// 创建一个全局的主题模式控制器
class ThemeController extends GetxController {
  final _box = Hive.box('appPrefrences');
  final themeMode = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    // 从本地存储加载主题设置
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

final routes = [
  GetPage(name: '/', page: () => const Welcome()),
  // dc
  GetPage(name: '/dc/main', page: () => const DcMainScreen()),
  GetPage(name: '/dc/container', page: () => const DcContainerScreen()),
  GetPage(
    name: '/dc/container/detail',
    page: () => const DcContainerDetailScreen(),
  ),
  GetPage(name: '/dc/image', page: () => const DcImageScreen()),
  GetPage(name: '/dc/config', page: () => const DcConfigScreen()),
  GetPage(name: '/dc/login', page: () => const DcLoginScreen()),
  GetPage(name: '/dc/backup', page: () => const DcBackupScreen()),
  GetPage(name: '/dc/update', page: () => const DcUpdateProgressScreen()),
];

setupHiveBox() async {
  final path = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(path.path);
  await Hive.openBox('appPrefrences');
}

// 添加应用绑定
class AppBindings extends Bindings {
  @override
  void dependencies() {
    Get.put(DcController());
    Get.put(ThemeController());
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print('准备初始化 Hive...');
  await setupHiveBox();
  print('Hive 初始化完成，准备 runApp');

  // 初始化主题控制器
  final themeController = Get.put(ThemeController());

  runApp(GetMaterialApp(
    initialBinding: AppBindings(), // 这里才注入 DcController
    theme: ThemeData.light(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: Colors.white,
      cardColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF333333),
        elevation: 0,
      ),
      colorScheme: ColorScheme.light(
        primary: Colors.blue.shade600,
        secondary: Colors.blueAccent.shade400,
        surface: Colors.white,
        background: Colors.white,
        error: Colors.red.shade600,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF333333)),
        bodyMedium: TextStyle(color: Color(0xFF666666)),
        titleLarge: TextStyle(color: Color(0xFF333333)),
        titleMedium: TextStyle(color: Color(0xFF333333)),
        titleSmall: TextStyle(color: Color(0xFF666666)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        fillColor: const Color(0xFFF5F5F5),
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade600,
          foregroundColor: Colors.white,
        ),
      ),
    ),
    darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xFF121212),
      cardColor: const Color(0xFF1E1E1E),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E1E1E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      colorScheme: ColorScheme.dark(
        primary: Colors.blue.shade300,
        secondary: Colors.blueAccent.shade200,
        surface: const Color(0xFF1E1E1E),
        background: const Color(0xFF121212),
        error: Colors.red.shade300,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Colors.white),
        bodyMedium: TextStyle(color: Colors.white70),
        titleLarge: TextStyle(color: Colors.white),
        titleMedium: TextStyle(color: Colors.white),
        titleSmall: TextStyle(color: Colors.white70),
      ),
      inputDecorationTheme: InputDecorationTheme(
        fillColor: const Color(0xFF2C2C2C),
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade300),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade700,
          foregroundColor: Colors.white,
        ),
      ),
    ),
    themeMode: themeController.themeMode.value, // 使用主题控制器的值
    title: 'Docker Copilot',
    getPages: routes,
    home: const DcLoginScreen(isLaunch: true),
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
