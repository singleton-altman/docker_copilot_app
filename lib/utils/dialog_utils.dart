import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

class DialogUtils {
  /// 统一的 Snackbar 样式
  static void showSnackbar({
    required String title,
    required String message,
    Color? backgroundColor,
    Color? colorText,
    Duration duration = const Duration(seconds: 2),
    SnackPosition position = SnackPosition.bottom,
  }) {
    Get.snackbar(
      title,
      message,
      snackPosition: position,
      backgroundColor: backgroundColor ?? Colors.blue.shade700.withOpacity(0.9),
      colorText: colorText ?? Colors.white,
      margin: const EdgeInsets.all(16),
      duration: duration,
      borderRadius: 12,
      maxWidth: 400,
    );
  }

  /// 统一的成功 Snackbar 样式
  static void showSuccessSnackbar(String title, String message) {
    showSnackbar(
      title: title,
      message: message,
      backgroundColor: Colors.green.shade700.withOpacity(0.9),
      duration: const Duration(seconds: 2),
    );
  }

  /// 统一的错误 Snackbar 样式
  static void showErrorSnackbar(String title, String message) {
    showSnackbar(
      title: title,
      message: message,
      backgroundColor: Colors.red.shade700.withOpacity(0.9),
      duration: const Duration(seconds: 3),
    );
  }

  /// 统一的警告 Snackbar 样式
  static void showWarningSnackbar(String title, String message) {
    showSnackbar(
      title: title,
      message: message,
      backgroundColor: Colors.orange.shade700.withOpacity(0.9),
      duration: const Duration(seconds: 2),
    );
  }

  /// 统一的确认对话框样式 (Material)
  static Future<bool?> showConfirmDialog({
    required BuildContext context,
    required String title,
    required String content,
    String confirmText = '确认',
    String cancelText = '取消',
  }) async {
    final theme = Theme.of(context);
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            content,
            style: const TextStyle(
              fontSize: 16,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                cancelText,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                confirmText,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 统一的确认对话框样式 (Cupertino)
  static Future<bool?> showCupertinoConfirmDialog({
    required BuildContext context,
    required String title,
    required String content,
    String confirmText = '确认',
    String cancelText = '取消',
  }) async {
    final theme = Theme.of(context);
    return showCupertinoDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return CupertinoAlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            CupertinoDialogAction(
              child: Text(
                cancelText,
                style: TextStyle(color: theme.colorScheme.primary),
              ),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              child: Text(
                confirmText,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    );
  }
}
