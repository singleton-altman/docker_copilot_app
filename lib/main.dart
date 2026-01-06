import 'package:docker_copilot_app/view/dc_backup_screen.dart';
import 'package:docker_copilot_app/view/dc_config_screen.dart';
import 'package:docker_copilot_app/view/dc_container_screen.dart';
import 'package:docker_copilot_app/view/dc_image_screen.dart';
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
  GetPage(name: '/dc/image', page: () => const DcImageScreen()),
  GetPage(name: '/dc/config', page: () => const DcConfigScreen()),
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
      // iOS 风格的纯黑背景，兼容 Cupertino AppBar
      scaffoldBackgroundColor: const Color(0xFF000000),
      cardColor: const Color(0xFF1C1C1E), // iOS 风格的卡片背景
      // 兼容 Cupertino AppBar 的配置
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF000000), // 纯黑背景，与 Cupertino 风格一致
        foregroundColor: Colors.white,
        elevation: 0,
        systemOverlayStyle: null, // 让系统自动处理状态栏
      ),
      // iOS 风格的配色方案
      colorScheme: ColorScheme.dark(
        primary: const Color(0xFF0A84FF), // iOS 系统蓝色
        secondary: const Color(0xFF5E5CE6), // iOS 紫色
        surface: const Color(0xFF1C1C1E), // iOS 表面色
        surfaceVariant: const Color(0xFF2C2C2E), // iOS 变体表面色
        error: const Color(0xFFFF453A), // iOS 红色
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
        onError: Colors.white,
        brightness: Brightness.dark,
      ),
      // 优化的文本主题，使用 iOS 风格的文本颜色
      textTheme: TextTheme(
        displayLarge: const TextStyle(color: Colors.white),
        displayMedium: const TextStyle(color: Colors.white),
        displaySmall: const TextStyle(color: Colors.white),
        headlineLarge: const TextStyle(color: Colors.white),
        headlineMedium: const TextStyle(color: Colors.white),
        headlineSmall: const TextStyle(color: Colors.white),
        titleLarge: const TextStyle(color: Colors.white),
        titleMedium: const TextStyle(color: Colors.white),
        titleSmall: TextStyle(
            color: const Color(0xFFEBEBF5).withOpacity(0.6)), // iOS 次要文本色
        bodyLarge: const TextStyle(color: Colors.white),
        bodyMedium: TextStyle(
            color: const Color(0xFFEBEBF5).withOpacity(0.6)), // iOS 次要文本色
        bodySmall: TextStyle(color: const Color(0xFFEBEBF5).withOpacity(0.6)),
        labelLarge: const TextStyle(color: Colors.white),
        labelMedium: TextStyle(color: const Color(0xFFEBEBF5).withOpacity(0.6)),
        labelSmall: TextStyle(color: const Color(0xFFEBEBF5).withOpacity(0.6)),
      ),
      // iOS 风格的输入框
      inputDecorationTheme: InputDecorationTheme(
        fillColor: const Color(0xFF1C1C1E), // iOS 输入框背景
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF0A84FF), // iOS 蓝色
            width: 2,
          ),
        ),
        hintStyle: TextStyle(
          color: Colors.white.withOpacity(0.3),
        ),
      ),
      // iOS 风格的按钮
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0A84FF), // iOS 蓝色
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      // iOS 风格的分隔线
      dividerColor: Colors.white.withOpacity(0.1),
      dividerTheme: DividerThemeData(
        color: Colors.white.withOpacity(0.1),
        thickness: 0.5,
        space: 1,
      ),
      // iOS 风格的图标主题
      iconTheme: const IconThemeData(
        color: Colors.white,
        size: 24,
      ),
      // iOS 风格的卡片主题
      cardTheme: CardTheme(
        color: const Color(0xFF1C1C1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 0.5,
          ),
        ),
      ),
      // iOS 风格的对话框背景
      dialogBackgroundColor: const Color(0xFF1C1C1E),
      // iOS 风格的底部导航栏
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF1C1C1E),
        selectedItemColor: Color(0xFF0A84FF),
        unselectedItemColor: Color(0xFFEBEBF5), // iOS 次要文本色
      ),
    ),
    themeMode: themeController.themeMode.value, // 使用主题控制器的值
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
