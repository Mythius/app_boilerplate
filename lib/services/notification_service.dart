import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Foreground-only "friend became available" notifications. AppState polls
/// GET /friends while the app is open and calls [notifyAvailable] whenever a
/// friend flips to available and the user has notifications on for them.
/// This intentionally doesn't cover push-while-killed — that needs APNs/FCM
/// device token registration on the backend, a bigger project than this MVP.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: darwinSettings),
    );

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  Future<void> notifyAvailable(String friendName) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'friend_available',
        'Friend availability',
        channelDescription: 'Notifies you when a friend becomes available to hang out',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      friendName.hashCode,
      'Hangout',
      '$friendName is available to hang out!',
      details,
    );
  }
}
