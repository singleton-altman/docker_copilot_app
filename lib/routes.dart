import 'package:get/get.dart';
import 'package:docker_copilot_app/view/welcome.dart';
import 'package:docker_copilot_app/view/dc_main_screen.dart';
import 'package:docker_copilot_app/view/dc_container_screen.dart';
import 'package:docker_copilot_app/view/dc_image_screen.dart';
import 'package:docker_copilot_app/view/dc_config_screen.dart';
import 'package:docker_copilot_app/view/dc_backup_screen.dart';
import 'package:docker_copilot_app/view/dc_update_progress_screen.dart';
import 'package:docker_copilot_app/view/dc_privacy_screen.dart';

final routes = [
  GetPage(name: '/', page: () => const DcMainScreen()),
  // dc
  GetPage(
    name: '/dc/main',
    page: () => const DcMainScreen(),
    canPop: false,
    popGesture: false,
    preventDuplicates: true,
  ),
  GetPage(name: '/dc/container', page: () => const DcContainerScreen()),
  GetPage(name: '/dc/image', page: () => const DcImageScreen()),
  GetPage(name: '/dc/config', page: () => const DcConfigScreen()),
  GetPage(name: '/dc/backup', page: () => const DcBackupScreen()),
  GetPage(name: '/dc/update', page: () => const DcUpdateProgressScreen()),
  GetPage(name: '/dc/privacy', page: () => const DcPrivacyScreen()),
];
