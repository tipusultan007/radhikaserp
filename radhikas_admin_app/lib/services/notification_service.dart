import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../screens/notifications_screen.dart';
import '../screens/sale_details_screen.dart';
import 'api_service.dart';
import '../theme/app_theme.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM Background message received: ${message.messageId}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    // 1. Request notification permission (Required for Android 13+ and iOS)
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    debugPrint('FCM Notification permission status: ${settings.authorizationStatus}');

    // 2. Enable foreground heads-up presentation
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 3. Subscribe to admins topic so backend can broadcast to all admins
    try {
      await _messaging.subscribeToTopic('admins');
      debugPrint('FCM Successfully subscribed to topic "admins"');
    } catch (e) {
      debugPrint('FCM Error subscribing to topic "admins": $e');
    }

    // 4. Log FCM device token
    try {
      final token = await _messaging.getToken();
      debugPrint('FCM Device Token: $token');
    } catch (e) {
      debugPrint('FCM Error getting token: $e');
    }

    // 5. Real-time foreground notification listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('FCM Foreground message received: ${message.data}');
      _showForegroundNotification(message);
    });

    // 6. Handle notification click when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('FCM Notification clicked from background: ${message.data}');
      _handleNotificationClick(message.data);
    });

    // 7. Check if app was launched from a terminated state via notification
    RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('FCM App opened from terminated notification: ${initialMessage.data}');
      Future.delayed(const Duration(milliseconds: 1200), () {
        _handleNotificationClick(initialMessage.data);
      });
    }
  }

  static void _showForegroundNotification(RemoteMessage message) {
    final title = message.notification?.title ?? message.data['title'] ?? 'New Admin Alert';
    final body = message.notification?.body ?? message.data['message'] ?? '';

    Get.snackbar(
      title,
      body,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.white,
      colorText: AppColors.onSurface,
      icon: Container(
        margin: const EdgeInsets.only(left: 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.notifications_active_rounded, color: AppColors.primary, size: 22),
      ),
      margin: const EdgeInsets.all(12),
      borderRadius: 14,
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      borderWidth: 1.5,
      boxShadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
      duration: const Duration(seconds: 5),
      isDismissible: true,
      onTap: (_) {
        _handleNotificationClick(message.data);
      },
    );
  }

  static Future<void> _handleNotificationClick(Map<String, dynamic> data) async {
    final invoiceNo = data['invoice_no']?.toString();

    if (invoiceNo != null && invoiceNo.isNotEmpty) {
      Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
      try {
        final response = await ApiService.get('/admin/sales?invoice_no=$invoiceNo');
        Get.back(); // close loading
        if (response.statusCode == 200) {
          final resData = jsonDecode(response.body)['sales'];
          final salesList = resData['data'] as List?;
          if (salesList != null && salesList.isNotEmpty) {
            Get.to(() => SaleDetailsScreen(sale: salesList.first));
            return;
          }
        }
      } catch (_) {
        Get.back();
      }
    }

    // Default route: Open Notifications screen
    Get.to(() => const NotificationsScreen());
  }
}

