import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../screens/notification_details_screen.dart';

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> initNotifications() async {
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      String? token = await _messaging.getToken();
      if (token != null) {
        await saveTokenToDatabase(token);
      }

      _messaging.onTokenRefresh.listen(saveTokenToDatabase);

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final prefs = await SharedPreferences.getInstance();
        final bool isEnabled = prefs.getBool('notifications_enabled') ?? true;

        if (!isEnabled) {
          print('🔇 Уведомления выключены в настройках, игнорируем пуш');
          return;
        }

        print('=================================');
        print('💌 УРА! ПРИШЛО УВЕДОМЛЕНИЕ (FOREGROUND)!');
        print('Заголовок: ${message.notification?.title}');
        print('Текст: ${message.notification?.body}');
        print('=================================');

        if (navigatorKey.currentContext != null) {
          ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
            SnackBar(
              content: Text('${message.notification?.title}: ${message.notification?.body}'),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Открыть',
                onPressed: () => _handleMessageClick(message),
              ),
            ),
          );
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageClick);

      RemoteMessage? initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageClick(initialMessage);
      }
    }
  }

  Future<void> saveTokenToDatabase(String token) async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        await _firestore.collection('users').doc(user.uid).set({
          'fcmToken': token,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        print('✅ Токен успешно сохранен в Firestore');
      } catch (e) {
        print('❌ Ошибка сохранения токена: $e');
      }
    }
  }

  void _handleMessageClick(RemoteMessage message) {
    print('👉 Обработка клика по уведомлению');
    
    final screen = message.data['screen'];
    final id = message.data['id'];

    if (screen == 'details' && id != null && navigatorKey.currentContext != null) {
      Navigator.push(
        navigatorKey.currentContext!,
        MaterialPageRoute(
          builder: (context) => NotificationDetailsScreen(transactionId: id.toString()),
        ),
      );
    }
  }
}