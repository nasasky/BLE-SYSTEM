import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

class PushService {
  PushService._();

  static final PushService instance = PushService._();

  bool _initialized = false;
  String? fcmToken;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _msgSub;
  void Function(RemoteMessage message)? onForegroundMessage;

  Future<void> init() async {
    if (_initialized) {
      if (fcmToken != null && fcmToken!.isNotEmpty) {
        await ApiClient.instance
            .syncDeviceInfo(pushToken: fcmToken!)
            .catchError((_) {});
      }
      return;
    }

    try {
      await Firebase.initializeApp();
    } catch (e) {
      // Safe fallback before google-services.json / GoogleService-Info.plist is added.
      debugPrint('[PushService] Firebase not configured yet: $e');
      return;
    }

    _initialized = true;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      _tokenSub?.cancel();
      _tokenSub = messaging.onRegistered.listen((newToken) {
        if (newToken.isEmpty) return;
        fcmToken = newToken;
        debugPrint('[PushService] FCM token registered');
        ApiClient.instance
            .syncDeviceInfo(pushToken: newToken)
            .catchError((_) {});
      });

      await messaging.register();

      _msgSub?.cancel();
      _msgSub = FirebaseMessaging.onMessage.listen((message) {
        onForegroundMessage?.call(message);
      });
    } catch (e) {
      debugPrint('[PushService] FCM setup error: $e');
    }
  }

  void dispose() {
    _tokenSub?.cancel();
    _msgSub?.cancel();
  }
}
