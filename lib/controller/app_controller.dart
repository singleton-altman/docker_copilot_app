import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/theme_controller.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

class AppController extends GetxService {
  final themeController = Get.put(ThemeController());

  Future<void> setupHiveBox() async {
    final path = await getApplicationDocumentsDirectory();
    await Hive.initFlutter(path.path);
    await Hive.openBox('appPrefrences');
  }
}
