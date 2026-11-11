import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  var _initialized = false;
  var _nextId = 1000;

  Future<void> init() async {
    if (_initialized) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
        linux: LinuxInitializationSettings(defaultActionName: '打开'),
      );
      await _plugin.initialize(settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      _initialized = true;
    } catch (_) {
      // 平台不支持通知（如 OHOS）时不阻塞主流程。
    }
  }

  Future<void> showContainerUpdate({
    required String containerName,
    required bool success,
    required String message,
  }) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.show(
        _nextId++,
        success ? '容器更新完成' : '容器更新失败',
        '$containerName\n${_trim(message)}',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'container_updates',
            '容器更新',
            channelDescription: '容器更新完成或失败提醒',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (_) {
      // 通知失败不影响任务结果。
    }
  }

  Future<void> showComposeResult({
    required String filename,
    required String action,
    required bool success,
    required String message,
  }) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.show(
        _nextId++,
        success ? 'Compose 执行完成' : 'Compose 执行失败',
        '$filename · $action\n${_trim(message)}',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'compose_jobs',
            'Compose 执行',
            channelDescription: 'Compose 部署与执行结果提醒',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (_) {
      // 通知失败不影响任务结果。
    }
  }

  String _trim(String message) {
    final value = message.trim();
    if (value.isEmpty) return '';
    return value.length <= 180 ? value : '${value.substring(0, 180)}…';
  }
}
