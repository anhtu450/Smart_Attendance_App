import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../main.dart'; // Thêm import main.dart để lấy scaffoldMessengerKey và navigatorKey
import '../widgets/notification_bell.dart';
import '../screens/course_detail_screen.dart';

class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  Future<void> init() async {
    // 1. Request permission
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('User granted permission: ${settings.authorizationStatus}');

    // 2. Listen to foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Received foreground message: ${message.notification?.title}');
      
      // Đồng bộ nảy số chuông thông báo ngay lập tức
      NotificationBell.fetchUnreadCount();

      if (message.notification != null) {
        // Cập nhật số đếm thông báo chưa đọc (dấu chấm đỏ trên chuông)
        globalUnreadCount.value += 1;

        // Hiển thị SnackBar trực tiếp
        final title = message.notification!.title ?? 'Thông báo';
        final body = message.notification!.body ?? '';

        scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (body.isNotEmpty) Text(body),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.blueAccent,
            margin: const EdgeInsets.only(top: 20, left: 20, right: 20),
            dismissDirection: DismissDirection.up,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });

    // 3. Khi app đang ở Background và người dùng bấm vào thông báo
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationClick(message);
    });

    // 4. Khi app bị tắt hoàn toàn (Terminated) và người dùng bấm vào thông báo
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        Future.delayed(const Duration(milliseconds: 500), () {
          _handleNotificationClick(message);
        });
      }
    });
  }

  void _handleNotificationClick(RemoteMessage message) {
    if (message.data.containsKey('courseId')) {
      final String courseId = message.data['courseId'];
      
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (context) => CourseDetailScreen(courseId: courseId),
        ),
      );
    }
  }

  Future<String?> getToken() async {
    try {
      if (kIsWeb) {
        return await _firebaseMessaging.getToken(
          vapidKey: 'BJEe-Z_LuaNBlGivG8i7wl6Vnoclqp7ByTXe5q3RrZOl1NGBqgyEjr0fetqeAGkFy1Unpl_lwKaqQFkL0m9p63s',
        );
      }
      final token = await _firebaseMessaging.getToken();
      debugPrint('FCM Native Device Token: $token');
      return token;
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }
}
