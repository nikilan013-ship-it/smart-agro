import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Less important problems (60 % or below) arrive as a phone notification
/// with Smart Agro's own alert sound (res/raw/smart_agro_alert.wav), not as a
/// call. Never throws: if notifications are off, the app still shows the
/// alert inside the app.
class AlertNotifier {
  AlertNotifier._();
  static final instance = AlertNotifier._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _id = 0;

  // A new channel id: Android fixes a channel's sound when it is first made.
  static const _channel = AndroidNotificationDetails(
    'smart_agro_alerts_v1',
    'Plant alerts',
    channelDescription: 'Smaller plant problems (calls are for important ones)',
    importance: Importance.high,
    priority: Priority.high,
    sound: RawResourceAndroidNotificationSound('smart_agro_alert'),
    playSound: true,
    enableVibration: true,
  );

  Future<void> init() async {
    if (_ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      if (!kIsWeb) {
        await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }
      _ready = true;
    } catch (_) {}
  }

  Future<void> show(String title, String body) async {
    if (!_ready || kIsWeb) return;
    try {
      await _plugin.show(
        id: _id++ % 1000,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(android: _channel),
      );
    } catch (_) {}
  }
}
