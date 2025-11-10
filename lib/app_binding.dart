import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/controller/theme_controller.dart';

// 添加应用绑定
class AppBindings extends Bindings {
  @override
  void dependencies() {
    Get.put(DcController());
    Get.put(ThemeController());
  }
}
