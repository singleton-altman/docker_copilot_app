import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/theme_controller.dart';
import 'package:docker_copilot_app/utils/shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppController extends GetxService {
  final themeController = Get.put(ThemeController());
}
