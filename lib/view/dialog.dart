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
  showCupertinoDialog(
    context: context,
    builder: (context) {
      return CupertinoAlertDialog(
        title: Text(title ?? '警告'),
        content: Text(message ?? '是否删除?'),
        actions: [
          CupertinoDialogAction(
            child: Text(
              '取消',
              style: Get.textTheme.titleMedium?.copyWith(
                color: Colors.grey[700],
              ),
            ),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          CupertinoDialogAction(
            onPressed: () {
              Navigator.of(context).pop();
              onOk?.call();
            },
            child: Text(
              okText,
              style: Get.textTheme.titleMedium?.copyWith(
                color: Colors.red,
              ),
            ),
          ),
        ],
      );
    },
  );
}
