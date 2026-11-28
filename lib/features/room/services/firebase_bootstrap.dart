import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../widget/services/calf_home_widget_service.dart';

/// Top-level FCM background handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Ignore if Firebase isn't configured on this platform/build.
  }

  final text = message.data['text']?.toString() ?? message.notification?.body;
  if (text != null && text.trim().isNotEmpty) {
    final senderName = message.data['senderName']?.toString() ?? 'Партнёр';
    await CalfHomeWidgetService.updateFromBackgroundNote(
      senderName: senderName,
      text: text.trim(),
    );
  }
}

/// Safely initializes Firebase when native config files (`google-services.json`
/// / `GoogleServiceInfo.plist`) are present, falling back gracefully otherwise.
abstract final class FirebaseBootstrap {
  static bool isFirebaseReady = false;

  static Future<bool> initialize() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      isFirebaseReady = false;
      return false;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      isFirebaseReady = true;
      return true;
    } catch (_) {
      isFirebaseReady = false;
      return false;
    }
  }
}
