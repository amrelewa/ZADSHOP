import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';

class IncomingPush {
  const IncomingPush({required this.title, required this.body, this.videoId});
  final String title;
  final String body;
  final String? videoId;
}

/// Push notifications ("360HELM is live now"). Behind an interface so the
/// web demo and tests run without Firebase Messaging.
abstract interface class PushNotifications {
  /// Asks permission, subscribes to the `live` topic and wires handlers.
  /// [onOpen] fires when the user taps a notification (app in background or
  /// closed); [onForeground] when one arrives while the app is open.
  Future<void> init({required void Function(IncomingPush) onOpen, required void Function(IncomingPush) onForeground});
}

class FcmPushNotifications implements PushNotifications {
  FcmPushNotifications(this._fcm);
  final FirebaseMessaging _fcm;
  bool _initialized = false;

  IncomingPush _map(RemoteMessage m) => IncomingPush(
        title: m.notification?.title ?? '360HELM',
        body: m.notification?.body ?? '',
        videoId: m.data['videoId'] as String?,
      );

  @override
  Future<void> init({required void Function(IncomingPush) onOpen, required void Function(IncomingPush) onForeground}) async {
    if (_initialized) return;
    _initialized = true;
    try {
      final settings = await _fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      // Show the system banner even while the app is open on iOS.
      await _fcm.setForegroundNotificationPresentationOptions(alert: false, badge: true, sound: true);
      if (!kIsWeb) await _fcm.subscribeToTopic(AppConfig.liveTopic);

      FirebaseMessaging.onMessage.listen((m) => onForeground(_map(m)));
      FirebaseMessaging.onMessageOpenedApp.listen((m) => onOpen(_map(m)));
      final initial = await _fcm.getInitialMessage();
      if (initial != null) onOpen(_map(initial));
    } catch (e) {
      // e.g. iOS simulator without APNs: never crash the app over push.
      debugPrint('push init failed: $e');
    }
  }
}

class NoopPushNotifications implements PushNotifications {
  @override
  Future<void> init({required void Function(IncomingPush) onOpen, required void Function(IncomingPush) onForeground}) async {}
}
