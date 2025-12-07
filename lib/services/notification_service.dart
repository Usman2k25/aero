import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    // Request permission
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (kDebugMode) {
        print('✅ User granted notification permission');
      }
    } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
      if (kDebugMode) {
        print('⚠️ User granted provisional permission');
      }
    } else {
      if (kDebugMode) {
        print('❌ User declined or has not accepted permission');
      }
    }

    // Initialize local notifications
    await _initializeLocalNotifications();

    // Get FCM Token
    _fcmToken = await _firebaseMessaging.getToken();
    if (kDebugMode) {
      print('📱 FCM Token: $_fcmToken');
      print('Copy this token to send test notifications from Firebase Console');
    }

    // Save token to database for the current user
    if (_fcmToken != null) {
      await _saveFcmTokenToDatabase(_fcmToken!);
    }

    // Listen for token refresh
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      _fcmToken = newToken;
      _saveFcmTokenToDatabase(newToken);
      if (kDebugMode) {
        print('🔄 FCM Token refreshed: $newToken');
      }
    });

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('📬 Got a message in FOREGROUND!');
        print('Message ID: ${message.messageId}');
        print('Message data: ${message.data}');
      }

      if (message.notification != null) {
        if (kDebugMode) {
          print('Notification Title: ${message.notification!.title}');
          print('Notification Body: ${message.notification!.body}');
        }

        // Show local notification when app is in foreground
        _showLocalNotification(
          title: message.notification!.title ?? 'Aero',
          body: message.notification!.body ?? '',
          payload: jsonEncode(message.data),
        );
      }
    });

    // Handle notification clicks when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('🔔 Notification clicked! App opened from background');
        print('Message data: ${message.data}');
      }
      _handleNotificationClick(message.data);
    });

    // Check if app was opened from a terminated state via notification
    RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      if (kDebugMode) {
        print('🔔 App opened from TERMINATED state via notification');
        print('Message data: ${initialMessage.data}');
      }
      _handleNotificationClick(initialMessage.data);
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          final data = jsonDecode(response.payload!);
          _handleNotificationClick(data);
        }
      },
    );

    // Create notification channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'This channel is used for important notifications.',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      channelDescription: 'This channel is used for important notifications.',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      notificationDetails,
      payload: payload,
    );

    if (kDebugMode) {
      print('✅ Local notification shown: $title - $body');
    }
  }

  void _handleNotificationClick(Map<String, dynamic> data) {
    if (kDebugMode) {
      print('🔔 Notification clicked with data: $data');
    }
    // You can add navigation logic here based on notification type
    // For example: navigate to specific ride, chat, etc.
  }

  Future<void> _saveFcmTokenToDatabase(String token) async {
    try {
      final user = await _getCurrentUserId();
      if (user != null) {
        await _dbRef.child('users/$user/fcmToken').set(token);
        if (kDebugMode) {
          print('💾 FCM token saved to database for user: $user');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving FCM token: $e');
      }
    }
  }

  Future<String?> _getCurrentUserId() async {
    // This will be called from auth context
    return null; // Implement based on your auth setup
  }

  // Send notification when someone joins a ride
  Future<void> sendRideJoinNotification({
    required String rideId,
    required String rideCreatorId,
    required String joinerName,
    required String destination,
  }) async {
    try {
      await _dbRef.child('notifications').push().set({
        'type': 'ride_joined',
        'rideId': rideId,
        'recipientId': rideCreatorId,
        'title': 'New Rider Joined! 🚗',
        'body': '$joinerName joined your ride to $destination',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'read': false,
      });

      // Also show local notification
      await _showLocalNotification(
        title: 'New Rider Joined! 🚗',
        body: '$joinerName joined your ride to $destination',
        payload: jsonEncode({'rideId': rideId, 'type': 'ride_joined'}),
      );

      if (kDebugMode) {
        print('✅ Ride join notification sent');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending ride join notification: $e');
      }
    }
  }

  // Send notification when someone leaves a ride
  Future<void> sendRideLeaveNotification({
    required String rideId,
    required String rideCreatorId,
    required String leaverName,
    required String destination,
  }) async {
    try {
      await _dbRef.child('notifications').push().set({
        'type': 'ride_left',
        'rideId': rideId,
        'recipientId': rideCreatorId,
        'title': 'Rider Left',
        'body': '$leaverName left your ride to $destination',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'read': false,
      });

      await _showLocalNotification(
        title: 'Rider Left',
        body: '$leaverName left your ride to $destination',
        payload: jsonEncode({'rideId': rideId, 'type': 'ride_left'}),
      );

      if (kDebugMode) {
        print('✅ Ride leave notification sent');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending ride leave notification: $e');
      }
    }
  }

  // Send notification for new chat message
  Future<void> sendNewMessageNotification({
    required String rideId,
    required List<String> participantIds,
    required String senderName,
    required String message,
  }) async {
    try {
      for (String participantId in participantIds) {
        await _dbRef.child('notifications').push().set({
          'type': 'new_message',
          'rideId': rideId,
          'recipientId': participantId,
          'title': 'New message from $senderName',
          'body': message,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'read': false,
        });
      }

      await _showLocalNotification(
        title: 'New message from $senderName',
        body: message,
        payload: jsonEncode({'rideId': rideId, 'type': 'new_message'}),
      );

      if (kDebugMode) {
        print('✅ New message notification sent');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending new message notification: $e');
      }
    }
  }

  // Send notification when ride is about to start
  Future<void> sendRideReminderNotification({
    required String rideId,
    required List<String> participantIds,
    required String destination,
    required DateTime rideTime,
  }) async {
    try {
      for (String participantId in participantIds) {
        await _dbRef.child('notifications').push().set({
          'type': 'ride_reminder',
          'rideId': rideId,
          'recipientId': participantId,
          'title': 'Ride Starting Soon! ⏰',
          'body': 'Your ride to $destination starts in 15 minutes',
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'read': false,
        });
      }

      await _showLocalNotification(
        title: 'Ride Starting Soon! ⏰',
        body: 'Your ride to $destination starts in 15 minutes',
        payload: jsonEncode({'rideId': rideId, 'type': 'ride_reminder'}),
      );

      if (kDebugMode) {
        print('✅ Ride reminder notification sent');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending ride reminder notification: $e');
      }
    }
  }

  // Manual test notification (for development/testing)
  Future<void> sendTestNotification({
    String title = 'Test Notification 🧪',
    String body = 'This is a test notification from Aero app',
  }) async {
    await _showLocalNotification(
      title: title,
      body: body,
      payload: jsonEncode({'type': 'test'}),
    );

    if (kDebugMode) {
      print('✅ Test notification sent: $title');
    }
  }

  Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
    if (kDebugMode) {
      print('✅ Subscribed to topic: $topic');
    }
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
    if (kDebugMode) {
      print('✅ Unsubscribed from topic: $topic');
    }
  }

  // Subscribe user to ride-specific topic
  Future<void> subscribeToRide(String rideId) async {
    await subscribeToTopic('ride_$rideId');
  }

  // Unsubscribe user from ride-specific topic
  Future<void> unsubscribeFromRide(String rideId) async {
    await unsubscribeFromTopic('ride_$rideId');
  }
}

// Top-level function for background handling
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kDebugMode) {
    print("📬 Handling a background message: ${message.messageId}");
    print("Message data: ${message.data}");
    if (message.notification != null) {
      print("Background notification: ${message.notification!.title} - ${message.notification!.body}");
    }
  }
}
