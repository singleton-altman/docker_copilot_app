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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupHiveBox();
  runApp(GetMaterialApp(
    initialBinding: AppBindings(), // Add initial binding
    theme: ThemeData.light(useMaterial3: true),
    darkTheme: ThemeData.dark(useMaterial3: true),
    title: 'Docker Copilot',
    getPages: routes,
    // theme: ThemeData.light(useMaterial3: true),
    // darkTheme: ThemeData.dark(useMaterial3: true),
    home: const DcLoginScreen(),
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
    locale: const Locale('zh'), // Set default locale to Chinese
  ));
}

// Define AppBindings
class AppBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DcController>(() => DcController());
  }
}
