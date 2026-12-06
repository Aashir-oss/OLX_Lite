import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_callkit_incoming/entities/android_params.dart';
import 'package:flutter_callkit_incoming/entities/call_kit_params.dart';
import 'package:flutter_callkit_incoming/entities/ios_params.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';

import 'firebase_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  try {
    await FirebaseService.initialize();
  } catch (_) {}
  final Map<String, dynamic> data = message.data;
  if (data['type'] == 'call' || data['kind'] == 'call') {
    await PushService.showCallkitFromData(data);
  }
}

class PushService {
  PushService._();

  static bool _isInitialized = false;

  static Future<void> init() async {
    if (_isInitialized) {
      return;
    }
    _isInitialized = true;
    try {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
    } catch (_) {}
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}
    try {
      await FlutterCallkitIncoming.requestNotificationPermission(<String, dynamic>{
        'title': 'Notification permission',
        'rationaleMessagePermission':
            'Notification permission is required, to show notification.',
        'postNotificationMessageRequired':
            'Notification permission is required, Please allow notification permission from setting.',
      });
    } catch (_) {}
    try {
      final bool canFullScreen =
          await FlutterCallkitIncoming.canUseFullScreenIntent();
      if (!canFullScreen) {
        await FlutterCallkitIncoming.requestFullIntentPermission();
      }
    } catch (_) {}
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.instance.onTokenRefresh.listen(_saveToken);
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user != null) {
        _saveTokenForUser(user.uid);
      }
    });
    final User? me = FirebaseAuth.instance.currentUser;
    if (me != null) {
      await _saveTokenForUser(me.uid);
    }
  }

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    final Map<String, dynamic> data = message.data;
    if (data['type'] == 'call' || data['kind'] == 'call') {
      await showCallkitFromData(data);
    }
  }

  static Future<void> _saveToken(String token) async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null || token.isEmpty) {
      return;
    }
    await _saveTokenForUser(me.uid, token: token);
  }

  static Future<void> _saveTokenForUser(
    String uid, {
    String? token,
  }) async {
    try {
      final String fcmToken =
          token ?? await FirebaseMessaging.instance.getToken() ?? '';
      if (fcmToken.isEmpty) {
        return;
      }
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        <String, dynamic>{'fcmToken': fcmToken},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  static Future<void> showCallkitFromData(
    Map<String, dynamic> data,
  ) async {
    final String chatId = data['chatId'] as String? ?? '';
    final String callerName =
        data['callerName'] as String? ?? 'Someone';
    final String type = data['type'] as String? ?? 'voice';
    if (chatId.isEmpty) {
      return;
    }
    final CallKitParams params = CallKitParams(
      id: chatId,
      nameCaller: callerName,
      appName: 'OLX Lite',
      handle: callerName,
      type: type == 'video' ? 1 : 0,
      
      duration: 60000,
      extra: <String, dynamic>{
        'chatId': chatId,
        'callerName': callerName,
        'type': type,
      },
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#618764',
        actionColor: '#4CAF50',
        textColor: '#ffffff',
        incomingCallNotificationChannelName: 'Incoming Call',
        missedCallNotificationChannelName: 'Missed Call',
        textAccept: 'Accept',
        textDecline: 'Decline',
      ),
      ios: const IOSParams(
        handleType: 'generic',
        supportsVideo: true,
        ringtonePath: 'system_ringtone_default',
      ),
    );
    try {
      await FlutterCallkitIncoming.showCallkitIncoming(params);
    } catch (_) {}
  }
}