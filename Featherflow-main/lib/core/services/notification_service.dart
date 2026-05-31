import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';

class NotificationService {
  static final _fs = FirebaseFirestore.instance;
  static final _fcm = FirebaseMessaging.instance;
  static bool _handlerSetup = false;

  static Future<String?> getFCMToken() async {
    try {
      await _fcm.requestPermission();
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }

  static Future<void> uploadToken(String token) async {
    try {
      await ApiService.post('/auth/users/fcm-token/', data: {'fcm_token': token});
    } catch (_) {}
  }

  static Stream<List<Map<String, dynamic>>> streamNotifications(String userId) {
    return _fs
        .collection('notifications/$userId')
        .orderBy('created_at', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => <String, dynamic>{'id': d.id, ...d.data()}).toList());
  }

  static Future<void> markAsRead(String userId, String notifId) {
    return _fs
        .collection('notifications/$userId')
        .doc(notifId)
        .update({'read': true});
  }

  static void setupForegroundHandler(GlobalKey<ScaffoldMessengerState> messengerKey) {
    if (_handlerSetup) return;
    _handlerSetup = true;
    FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
      final title = msg.notification?.title ?? '';
      final body = msg.notification?.body ?? '';
      final text = body.isNotEmpty ? '$title: $body' : title;
      if (text.isEmpty) return;
      messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 4)),
      );
    });
  }
}
