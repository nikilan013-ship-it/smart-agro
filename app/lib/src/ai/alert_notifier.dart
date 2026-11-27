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

  // Important problems (above 60 %): a full-screen call alert that shows over the
  // lock screen, rings with the phone's ringtone and opens the call screen.
  static const _callChannel = AndroidNotificationDetails(
    'smart_agro_calls_v1',
    'Plant calls',
    channelDescription: 'Important plant problems ring like a phone call',
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.call,
    fullScreenIntent: true,
    ongoing: true,
    autoCancel: true,
    timeoutAfter: 40000,
    playSound: true,
    sound: UriAndroidNotificationSound('content://settings/system/ringtone'),
    audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
    enableVibration: true,
    visibility: NotificationVisibility.public,
  );
  static const callId = 9001;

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
        await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestFullScreenIntentPermission();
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

  /// Rings over the lock screen. Tapping it (or Android showing it full screen)
  /// brings the app to the front, where the call screen is already open.
  Future<void> showCall(String title, String body) async {
    if (!_ready || kIsWeb) return;
    try {
      await _plugin.show(
        id: callId,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(android: _callChannel),
      );
    } catch (_) {}
  }

  Future<void> askFullScreen() async {
    if (kIsWeb) return;
    try {
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestFullScreenIntentPermission();
    } catch (_) {}
  }

  Future<void> cancelCall() async {
    if (!_ready || kIsWeb) return;
    try {
      await _plugin.cancel(id: callId);
    } catch (_) {}
  }
}
