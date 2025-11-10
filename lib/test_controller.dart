import 'package:get/get.dart';

class TestController extends GetxController {
  final count = 0.obs;
  @override
  void onInit() {
    super.onInit();
  }

  void increment() {
    count.value++;
  }
}
