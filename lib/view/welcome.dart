import 'dart:io';

import 'package:docker_copilot_app/controller/app_controller.dart';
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
  // 不再手动初始化控制器，而是从 GetX 中获取
  late final DcController dcController = Get.put(DcController());
  final appController = Get.put(AppController());
  @override
  void initState() {
    super.initState();
    autoLogin();
  }

  autoLogin() async {
    try {
      final result = await dcController.start();
      final msg = result ? '自动登录成功' : '自动登录失败';
      final arguments = {'isLoginSuccess': result ? true : false};
      Get.snackbar('提示', '$msg，跳转中...');
      if (Platform.isIOS || Platform.isAndroid) {
        Get.offAndToNamed('/dc/main', arguments: arguments);
      } else {
        Get.toNamed('/dc/main', arguments: arguments);
      }
    } catch (e) {
      Get.snackbar('错误', '自动登录失败 $e');
      Get.offAndToNamed('/dc/main', arguments: {'isLoginSuccess': false});
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Obx(() => Image.asset(
                  dcController.selectedLogoPath.value,
                  width: 120,
                  height: 120,
                )),
            const SizedBox(height: 24),
            const SizedBox(height: 24),
            const Text(
              'Docker Copilot',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Obx(() {
              if (dcController.isLoginSuccess.value) {
                return TextButton(
                  onPressed: () {
                    Get.toNamed('/dc/main',
                        arguments: {'isLoginSuccess': true});
                  },
                  child: const Text('自动登录成功, 点击跳转'),
                );
              } else {
                return const CupertinoActivityIndicator();
              }
            }),
          ],
        ),
      ),
    );
  }
}
