import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local notifications only.
///
/// Used for one thing: telling the user an agent finished a task.
/// No push server, no cloud messaging, no identifiers leave the device.
class LocalNotifier {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  static Future<void> agentFinished(String agentName) async {
    if (!_ready) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'agent_finished',
        'انتهاء الوكيل',
        channelDescription: 'إشعار عند انتهاء وكيل برمجة من مهمة',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      agentName.hashCode,
      'انتهى الوكيل: $agentName',
      'راجع التعديلات المقترحة ووافق عليها أو ارفضها.',
      details,
    );
  }
}
