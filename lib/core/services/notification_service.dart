import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../providers/app_providers.dart';

/// Notification types used in the app.
enum NotificationType {
  match,
  message,
  blitzInvite,
  blitzVoteRequest,
  friendRequest,
  groupInvite,
  soloConnection,
  soloMatch,
  general,
}

/// Parsed notification data.
class AppNotification {
  final NotificationType type;
  final String? title;
  final String? body;
  final Map<String, dynamic> data;

  const AppNotification({
    required this.type,
    this.title,
    this.body,
    this.data = const {},
  });

  factory AppNotification.fromRemoteMessage(RemoteMessage message) {
    final data = message.data;
    final notification = message.notification;

    NotificationType type = NotificationType.general;
    final typeStr = data['type'] as String?;
    if (typeStr != null) {
      // Map snake_case from backend to camelCase enum values (case-insensitive)
      final mapped = switch (typeStr.toLowerCase()) {
        'solo_connection' => 'soloConnection',
        'solo_match' => 'soloMatch',
        'blitz_invite' => 'blitzInvite',
        'blitz_vote_request' => 'blitzVoteRequest',
        'friend_request' => 'friendRequest',
        'group_invite' => 'groupInvite',
        _ => typeStr.toLowerCase(),
      };
      type = NotificationType.values.firstWhere(
        (t) => t.name == mapped,
        orElse: () => NotificationType.general,
      );
    }

    return AppNotification(
      type: type,
      title: notification?.title ?? data['title'] as String?,
      body: notification?.body ?? data['body'] as String?,
      data: data,
    );
  }

  /// Get the route to navigate to based on notification type.
  String? get route => targetRoute;

  /// Get the route to navigate to based on notification type.
  String? get targetRoute {
    switch (type) {
      case NotificationType.match:
        final matchId = data['match_id'];
        if (matchId != null) return '/matches/$matchId';
        return '/matches';
      case NotificationType.message:
        final chatId = data['chat_id'];
        if (chatId != null) return '/chat/$chatId';
        return '/chats';
      case NotificationType.blitzInvite:
        return '/blitz';
      case NotificationType.blitzVoteRequest:
        final interactionId = data['interaction_id'];
        if (interactionId != null) return '/blitz/consensus/$interactionId';
        return '/blitz';
      case NotificationType.friendRequest:
        return '/friends';
      case NotificationType.groupInvite:
        final groupId = data['group_id'];
        if (groupId != null) return '/groups/$groupId';
        return '/home';
      case NotificationType.soloConnection:
        return '/solo/connections';
      case NotificationType.soloMatch:
        final matchId = data['solo_match_id'];
        if (matchId != null) return '/solo/coordination/$matchId';
        return '/solo/connections';
      case NotificationType.general:
        return '/notifications';
    }
  }
}

/// Android notification channel ID.
const _androidChannelId = 'blitz_notifications';
const _androidChannelName = 'SquadUp Notifications';
const _androidChannelDesc = 'Push notifications from SquadUp';

/// Service for handling push notifications.
class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final _messaging = FirebaseMessaging.instance;
  final _notificationController = StreamController<AppNotification>.broadcast();
  final _localNotifications = FlutterLocalNotificationsPlugin();
  String? _fcmToken;
  bool _initialized = false;
  ApiClient? _apiClient;

  /// Callback for when a notification is tapped.
  void Function(AppNotification)? onNotificationTap;

  /// Stream of incoming notifications.
  Stream<AppNotification> get onNotification => _notificationController.stream;

  /// Current FCM token.
  String? get fcmToken => _fcmToken;

  /// Set the API client for registering tokens with the backend.
  void setApiClient(ApiClient client) {
    _apiClient = client;
    // If we already have a token, register it
    if (_fcmToken != null) {
      _registerTokenWithBackend(_fcmToken!);
    }
  }

  /// Initialize the notification service.
  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize local notifications plugin
    await _initLocalNotifications();

    // Request permission
    await requestPermission();

    // Get FCM token - on iOS, APNS token must be available first
    await _initializeFcmToken();

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((token) {
      _fcmToken = token;
      debugPrint('FCM Token refreshed: $token');
      _registerTokenWithBackend(token);
    });

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle background/terminated message taps
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Check for initial message (app opened from terminated state)
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }

    _initialized = true;
  }

  /// Initialize the flutter_local_notifications plugin.
  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    // Create Android notification channel
    if (Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _androidChannelId,
              _androidChannelName,
              description: _androidChannelDesc,
              importance: Importance.high,
              playSound: true,
              enableVibration: true,
            ),
          );
    }
  }

  /// Handle tap on a local notification.
  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;

    // Parse the notification type from payload
    NotificationType type = NotificationType.general;
    try {
      type = NotificationType.values.firstWhere(
        (t) => t.name == payload,
        orElse: () => NotificationType.general,
      );
    } catch (_) {}

    final notification = AppNotification(type: type);
    onNotificationTap?.call(notification);
    _notificationController.add(notification);
  }

  /// Register the FCM token with the backend.
  Future<void> _registerTokenWithBackend(String token) async {
    if (_apiClient == null) {
      debugPrint('API client not set, cannot register FCM token');
      return;
    }

    // Only register if user is authenticated
    if (FirebaseAuth.instance.currentUser == null) {
      debugPrint('No authenticated user, skipping FCM token registration');
      return;
    }

    try {
      final platform = Platform.isIOS ? 'ios' : 'android';
      await _apiClient!.registerDeviceToken(
        token: token,
        platform: platform,
      );
      debugPrint('FCM token registered with backend');
    } catch (e) {
      debugPrint('Failed to register FCM token: $e');
    }
  }

  /// Unregister the device token (call on logout).
  Future<void> unregisterToken() async {
    if (_fcmToken == null || _apiClient == null) return;

    try {
      await _apiClient!.unregisterDeviceToken(_fcmToken!);
      debugPrint('FCM token unregistered from backend');
    } catch (e) {
      debugPrint('Failed to unregister FCM token: $e');
    }
  }

  /// Get FCM token, waiting for APNS token on iOS if needed.
  Future<void> _initializeFcmToken() async {
    try {
      // On iOS, we need to wait for the APNS token before getting FCM token
      if (Platform.isIOS) {
        // Check if APNS token is available
        String? apnsToken = await _messaging.getAPNSToken();

        // If not available, wait a bit and retry (up to 10 seconds)
        if (apnsToken == null) {
          debugPrint('APNS token not ready, waiting...');
          for (int i = 0; i < 10; i++) {
            await Future.delayed(const Duration(seconds: 1));
            apnsToken = await _messaging.getAPNSToken();
            if (apnsToken != null) {
              debugPrint('APNS token received after ${i + 1}s');
              break;
            }
          }
        }

        if (apnsToken == null) {
          debugPrint('APNS token not available after waiting. FCM may not work.');
          return;
        }
      }

      _fcmToken = await _messaging.getToken();
      debugPrint('FCM Token: $_fcmToken');
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      // Don't crash the app - notifications just won't work
    }
  }

  /// Request notification permissions.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;

    debugPrint('Notification permission: ${settings.authorizationStatus}');
    return granted;
  }

  /// Check if notifications are enabled.
  Future<bool> areNotificationsEnabled() async {
    final settings = await _messaging.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Subscribe to a topic.
  Future<void> subscribeToTopic(String topic) async {
    await _messaging.subscribeToTopic(topic);
    debugPrint('Subscribed to topic: $topic');
  }

  /// Unsubscribe from a topic.
  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
    debugPrint('Unsubscribed from topic: $topic');
  }

  /// Show a local notification for foreground messages.
  void showLocalNotification(AppNotification notification) {
    debugPrint('Local notification: ${notification.title} - ${notification.body}');

    _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      notification.title ?? 'SquadUp',
      notification.body ?? '',
      NotificationDetails(
        android: const AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: _androidChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: notification.type.name,
    );

    // Also add to stream for in-app listeners
    _notificationController.add(notification);
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground message received: ${message.messageId}');
    final notification = AppNotification.fromRemoteMessage(message);
    showLocalNotification(notification);
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    debugPrint('Message opened app: ${message.messageId}');
    final notification = AppNotification.fromRemoteMessage(message);
    _notificationController.add(notification);
  }

  /// Dispose resources.
  void dispose() {
    _notificationController.close();
  }
}

/// Background message handler (must be top-level function).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background message: ${message.messageId}');
  // Handle background message if needed
  // Note: Cannot access providers here as app is not fully initialized
}

// ─── Riverpod Providers ───────────────────────────────────────────

/// Provider for the notification service.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService.instance;

  // Wire up the API client when available
  try {
    final apiClient = ref.watch(apiClientProvider);
    service.setApiClient(apiClient);
  } catch (e) {
    // API client not available yet (auth not initialized)
    debugPrint('API client not available for notifications yet');
  }

  return service;
});

/// Provider for FCM token - also registers with backend.
final fcmTokenProvider = FutureProvider<String?>((ref) async {
  final service = ref.watch(notificationServiceProvider);
  await service.initialize();

  // Ensure token is registered when we have one
  if (service.fcmToken != null) {
    try {
      final apiClient = ref.watch(apiClientProvider);
      service.setApiClient(apiClient);
    } catch (_) {}
  }

  return service.fcmToken;
});

/// Stream provider for incoming notifications.
final incomingNotificationProvider = StreamProvider<AppNotification>((ref) {
  final service = ref.watch(notificationServiceProvider);
  return service.onNotification;
});

/// Provider for notification permission status.
final notificationPermissionProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(notificationServiceProvider);
  return service.areNotificationsEnabled();
});
