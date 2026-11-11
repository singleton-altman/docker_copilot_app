import 'dart:async';

import 'package:docker_copilot_app/core/diagnostics/crash_log_store.dart';
import 'package:docker_copilot_app/view/dc_privacy_screen.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

const privacyAcceptedKey = 'agreedToPrivacyPolicy';

bool hasAcceptedPrivacyPolicy() {
  if (!Hive.isBoxOpen('appPrefrences')) return false;
  return Hive.box('appPrefrences')
          .get(privacyAcceptedKey, defaultValue: false) ==
      true;
}

Future<void> setPrivacyPolicyAccepted(bool value) {
  return Hive.box('appPrefrences').put(privacyAcceptedKey, value);
}

Future<bool> ensurePrivacyConsent(BuildContext context) async {
  if (hasAcceptedPrivacyPolicy()) return true;
  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: const Text('隐私政策'),
      content: const Text(
        '连接服务器前，请阅读并同意隐私政策。应用只在本机保存服务器配置与脱敏诊断日志，'
        '不会将访问密钥或服务器数据上传到第三方。',
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).push(
              MaterialPageRoute<void>(
                builder: (_) => const DcPrivacyScreen(),
              ),
            );
          },
          child: const Text('查看全文'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('不同意'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('同意并继续'),
        ),
      ],
    ),
  );
  if (accepted != true) return false;
  await setPrivacyPolicyAccepted(true);
  unawaited(CrashReporter.enableRemoteReporting());
  return true;
}
