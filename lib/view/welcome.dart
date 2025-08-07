import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';

class Welcome extends StatefulWidget {
  const Welcome({super.key});

  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  // 不再手动初始化控制器，而是从 GetX 中获取
  late final DcController dcController = Get.find<DcController>();
  
  @override
  void initState() {
    super.initState();
    
    // 启动控制器初始化
    dcController.start().then((_) {
      // 添加延迟以确保初始化完成，然后跳转到主页面
      Timer(const Duration(milliseconds: 800), () {
        if (mounted) {
          // 根据用户是否已登录决定跳转到哪个页面
          if (dcController.config.value != null) {
            Get.offNamed('/dc/main');
          } else {
            Get.offNamed('/dc/main');
          }
        }
      });
    });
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
            const CupertinoActivityIndicator(),
            const SizedBox(height: 24),
            const Text(
              'Docker Copilot',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}