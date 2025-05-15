import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Welcome extends StatefulWidget {
  const Welcome({super.key});

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final dcController = Get.put(DcController());
  @override
  void initState() {
    super.initState();
    dcController.start();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DcController>();
    return Scaffold(
      body: Center(
        child: Obx(() => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              controller.selectedLogoPath.value,
              width: 120,
              height: 120,
            ),
            const SizedBox(height: 24),
            const CupertinoActivityIndicator(),
          ],
        )),
      ),
    );
  }
}
