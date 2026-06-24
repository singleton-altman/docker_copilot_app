import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

showDelDialog(
  BuildContext context,
  Function()? onOk, {
  String? title,
  String? message,
  String okText = '删除',
}) {
  final theme = Theme.of(context);
  Get.snackbar(
    title ?? '警告',
    message ?? '是否删除?',
    backgroundColor: theme.colorScheme.primary.withOpacity(0.9),
    colorText: Colors.white,
    duration: const Duration(seconds: 5),
    snackPosition: SnackPosition.BOTTOM,
    mainButton: TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: () {
        onOk?.call();
      },
      child: Text(okText),
    ),
  );
}
