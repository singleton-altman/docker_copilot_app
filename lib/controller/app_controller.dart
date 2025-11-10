import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/theme_controller.dart';

class AppController extends GetxService {
  final themeController = Get.put(ThemeController());
}
