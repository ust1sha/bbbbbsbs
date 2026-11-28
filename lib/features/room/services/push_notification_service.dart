import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_bootstrap.dart';

/// Manages FCM permissions, device tokens, and foreground/tapped courier notes.
class PushNotificationService {
  PushNotificationService({
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  static const String notesChannelId = 'barashik_notes';
  static const String notesChannelName = 'Записки от телёнка';
  static const String notesChannelDesc =
      'Уведомления о новых записках и заботе от партнёра';

  final FlutterLocalNotificationsPlugin _localNotifications;

  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _fgMessageSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  String? currentToken;

  Future<void> initialize({
    required ValueChanged<String> onTokenChanged,
    ValueChanged<String>? onNoteTapped,
  }) async {
    if (!FirebaseBootstrap.isFirebaseReady) return;

    await _initLocalNotifications(onNoteTapped: onNoteTapped);

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // firebase-admin multicast expects FCM registration tokens (not FIDs).
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        currentToken = token;
        onTokenChanged(token);
      }

      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty) {
          currentToken = newToken;
          onTokenChanged(newToken);
        }
      });

      _fgMessageSub = FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ??
            (message.data['senderName'] != null
                ? '💌 Записка от ${message.data['senderName']}'
                : '💌 Записка от телёнка');
        final body = message.notification?.body ??
            message.data['text']?.toString() ??
            '';
        if (body.isNotEmpty) {
          showLocalNoteNotification(
            title: title,
            body: body,
            payload: message.data['roomCode']?.toString(),
          );
        }
      });

      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final code = message.data['roomCode']?.toString();
        if (code != null && code.isNotEmpty) {
          onNoteTapped?.call(code);
        }
      });

      final initialMsg = await messaging.getInitialMessage();
      final initialCode = initialMsg?.data['roomCode']?.toString();
      if (initialCode != null && initialCode.isNotEmpty) {
        onNoteTapped?.call(initialCode);
      }
    } catch (_) {
      // Gracefully skip if Play Services / APNs isn't available on device.
    }
  }

  Future<void> _initLocalNotifications({
    ValueChanged<String>? onNoteTapped,
  }) async {
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _localNotifications.initialize(
        settings,
        onDidReceiveNotificationResponse: (details) {
          final payload = details.payload;
          if (payload != null && payload.isNotEmpty) {
            onNoteTapped?.call(payload);
          }
        },
      );

      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            notesChannelId,
            notesChannelName,
            description: notesChannelDesc,
            importance: Importance.high,
          ),
        );
      }
    } catch (_) {
      // Safe fallback in unsupported environments.
    }
  }

  Future<void> showLocalNoteNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          notesChannelId,
          notesChannelName,
          channelDescription: notesChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      await _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 30),
        title,
        body,
        details,
        payload: payload,
      );
    } catch (_) {}
  }

  void dispose() {
    _tokenSub?.cancel();
    _fgMessageSub?.cancel();
    _openedAppSub?.cancel();
  }
}
