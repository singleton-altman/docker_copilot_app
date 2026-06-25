import 'dart:io';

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
  final selectedLogoPath = 'assets/images/icon-1024.png'.obs;
  late final DcController dcController = Get.find<DcController>();

  @override
  void initState() {
    super.initState();
    _autoLogin();
  }

  Future<void> _autoLogin() async {
    var isLoginSuccess = false;
    try {
      isLoginSuccess = await dcController.start(null);
    } catch (_) {}

    if (!mounted) return;

    final arguments = {'isLoginSuccess': isLoginSuccess};
    if (Platform.isIOS || Platform.isAndroid) {
      Get.offAllNamed('/dc/main', arguments: arguments);
    } else {
      Get.offNamed('/dc/main', arguments: arguments);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              selectedLogoPath.value,
              width: 120,
              height: 120,
            ),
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
