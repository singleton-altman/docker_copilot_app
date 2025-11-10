import 'dart:io';

import 'package:docker_copilot_app/controller/app_controller.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/view/dc_main_screen.dart';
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
