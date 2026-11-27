import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps Smart Agro's plant watcher running while the phone is locked or the app
/// is in the background: an Android foreground service with a small, quiet
/// "watching your plant" notification. The watcher itself still runs in the app
/// (CallWatcher); this only stops Android from pausing or killing it.
/// Never throws: if it cannot start, calls still work while the app is open.
class PlantWatchService {
  PlantWatchService._();

  static Future<bool> start({required bool tamil}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'smart_agro_watch_v1',
          channelName: 'Plant watch',
          channelDescription: 'Keeps watching your plant so it can call you',
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
        ),
        iosNotificationOptions: const IOSNotificationOptions(),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          allowWakeLock: true,
          allowWifiLock: true,
        ),
      );
      if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
        await FlutterForegroundTask.requestIgnoreBatteryOptimization();
      }
      await askCallPermissionsOnce();
      if (await FlutterForegroundTask.isRunningService) return true;
      final r = await FlutterForegroundTask.startService(
        serviceId: 4242,
        serviceTypes: [ForegroundServiceTypes.specialUse],
        notificationTitle: 'Smart Agro',
        notificationText: tamil ? 'உங்கள் செடியைக் கவனித்துக்கொண்டிருக்கிறது' : 'Watching your plant',
        callback: keepAliveCallback,
      );
      return r is ServiceRequestSuccess;
    } catch (_) {
      return false;
    }
  }
}

/// Called when an important call starts while the phone is locked, off or the
/// app is in the background: turn the screen on and bring the call to the front.
Future<void> wakeForCall() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    if (await FlutterForegroundTask.isAppOnForeground) return;
    FlutterForegroundTask.wakeUpScreen();
    FlutterForegroundTask.setOnLockScreenVisibility(true);
    FlutterForegroundTask.launchApp();
  } catch (_) {}
}

/// After the call: the app no longer shows over the lock screen.
void callScreenDone() {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    FlutterForegroundTask.setOnLockScreenVisibility(false);
  } catch (_) {}
}

/// "Display over other apps" lets the call open over the lock screen.
/// Asked once automatically; More → Call setup opens it again any time.
Future<void> askCallPermissionsOnce() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('asked_call_overlay_v1') ?? false) return;
    await prefs.setBool('asked_call_overlay_v1', true);
    if (!await FlutterForegroundTask.canDrawOverlays) await FlutterForegroundTask.openSystemAlertWindowSettings();
  } catch (_) {}
}

/// More → Call setup: open each setting the lock-screen call needs.
Future<({bool overlay, bool battery})> callSetupStatus() async {
  try {
    return (overlay: await FlutterForegroundTask.canDrawOverlays, battery: await FlutterForegroundTask.isIgnoringBatteryOptimizations);
  } catch (_) {
    return (overlay: false, battery: false);
  }
}

Future<void> openOverlaySetting() async {
  try {
    await FlutterForegroundTask.openSystemAlertWindowSettings();
  } catch (_) {}
}

Future<void> openBatterySetting() async {
  try {
    await FlutterForegroundTask.requestIgnoreBatteryOptimization();
  } catch (_) {}
}

@pragma('vm:entry-point')
void keepAliveCallback() => FlutterForegroundTask.setTaskHandler(_IdleHandler());

/// Does nothing on its own: the service exists so the app process stays alive.
class _IdleHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}
  @override
  void onRepeatEvent(DateTime timestamp) {}
  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}
