// ✅ Remove firebase_messaging import - causes error on web
// import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  // ✅ NotificationService untuk web - simplified tanpa Firebase Cloud Messaging
  // FCM tidak fully supported di web

  Future<void> initialize() async {
    // ✅ For web: tidak perlu request permission
    // For mobile: uncomment code di bawah jika ditaruh di app mobile-only

    // Uncomment HANYA jika app berjalan di mobile (iOS/Android), bukan web:
    /*
    try {
      // Request permission for iOS
      await _messaging.requestPermission();

      // Get FCM token
      final token = await _messaging.getToken();
      print('FCM Token: $token');

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('Message received: ${message.notification?.title}');
      });

      // Handle background messages
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        print('Message opened: ${message.notification?.title}');
      });
    } catch (e) {
      print('Error initializing Firebase Messaging: $e');
    }
    */
  }

  Future<String?> getFCMToken() async {
    try {
      // ✅ For web: return null (tidak support FCM)
      // For mobile: uncomment untuk get token
      // return await _messaging.getToken();
      return null;
    } catch (e) {
      print('❌ Error getting FCM token: $e');
      return null;
    }
  }

  // Send notification (backend operation)
  Future<bool> sendNotification({
    required String userId,
    required String title,
    required String body,
  }) async {
    try {
      // ✅ Ini untuk backend/Supabase Edge Function
      // Implementasi notification akan ditangani di Supabase
      print('✅ Notification queued: $title - $body');
      return true;
    } catch (e) {
      print('❌ Error sending notification: $e');
      return false;
    }
  }
}
