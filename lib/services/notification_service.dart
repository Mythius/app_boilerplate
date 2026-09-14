import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

/// "Friend became available" notifications, delivered by the backend via
/// Firebase Cloud Messaging (see hangout-server's tools/fcm.ts) so they
/// arrive whether the app is foregrounded, backgrounded, or fully closed.
/// This service just wires the device up to receive them: local-notification
/// display (foreground messages need to be shown manually — Android only
/// auto-displays FCM notification payloads in the background/killed state),
/// permission, and the device token the backend needs to target this device.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Intentionally empty: Android renders the notification from the FCM
  // payload's `notification` block on its own while backgrounded/killed.
  // Firebase requires a top-level handler to be registered regardless.
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _firebaseReady = false;

  static const _channel = AndroidNotificationDetails(
    'friend_available',
    'Friend availability',
    channelDescription: 'Notifies you when a friend becomes available to hang out',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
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

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      await FirebaseMessaging.instance.requestPermission();
      FirebaseMessaging.onMessage.listen(_showForegroundMessage);
      _firebaseReady = true;
    } catch (e) {
      // Expected on iOS until push is set up there too (no
      // GoogleService-Info.plist yet) — local notifications still work.
      debugPrint('Firebase Messaging unavailable: $e');
    }
  }

  /// The device's current FCM token, to register with the backend so it
  /// knows where to push this device's notifications. Null if unavailable
  /// (e.g. no network yet, or push isn't configured on this platform).
  Future<String?> getToken() async {
    if (!_firebaseReady) return null;
    return FirebaseMessaging.instance.getToken();
  }

  /// FCM occasionally rotates the device token; re-register with the
  /// backend whenever that happens. Empty (never emits) if push isn't set
  /// up on this platform yet.
  Stream<String> get onTokenRefresh =>
      _firebaseReady ? FirebaseMessaging.instance.onTokenRefresh : const Stream.empty();

  Future<void> _showForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    // Android renders the sender's profile picture itself when the app is
    // backgrounded, but a foreground notification is built here, so the image
    // has to be fetched and handed over as a local file.
    final avatarPath = await _downloadToTempFile(notification.android?.imageUrl);
    final android = avatarPath == null
        ? _channel
        : AndroidNotificationDetails(
            _channel.channelId,
            _channel.channelName,
            channelDescription: _channel.channelDescription,
            importance: _channel.importance,
            priority: _channel.priority,
            largeIcon: FilePathAndroidBitmap(avatarPath),
          );

    await _plugin.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(android: android, iOS: const DarwinNotificationDetails()),
    );
  }

  /// Best-effort — a notification without its picture beats no notification.
  Future<String?> _downloadToTempFile(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final file = File('${Directory.systemTemp.path}/notif_${url.hashCode}.img');
      await file.writeAsBytes(res.bodyBytes);
      return file.path;
    } catch (e) {
      debugPrint('Could not load notification image: $e');
      return null;
    }
  }
}
