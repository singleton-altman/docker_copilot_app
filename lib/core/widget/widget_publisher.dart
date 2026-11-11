import 'package:docker_copilot_app/core/widget/widget_snapshot.dart';
import 'package:flutter/services.dart';

class WidgetPublisher {
  static const _channel = MethodChannel('com.mediasaber.dockerCopilot/native');

  static Future<void> publish(WidgetSnapshot snapshot) async {
    try {
      await _channel.invokeMethod<void>(
        'kUpdateWidgetSnapshot',
        snapshot.toJson(),
      );
    } catch (_) {
      // 平台未实现 Widget 时不影响主流程。
    }
  }
}
