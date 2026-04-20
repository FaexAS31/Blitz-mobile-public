import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/theme_providers.dart';
import '../core/services/deep_link_service.dart';
import '../core/services/notification_service.dart';
import '../core/theme/app_theme.dart';
import '../shared/widgets/biometric_lock_screen.dart';
import '../shared/widgets/connectivity_banner.dart';
import 'auth_session_listener.dart';
import 'router.dart';

class BlitzApp extends ConsumerStatefulWidget {
  const BlitzApp({super.key});

  @override
  ConsumerState<BlitzApp> createState() => _BlitzAppState();
}

class _BlitzAppState extends ConsumerState<BlitzApp> {
  @override
  void initState() {
    super.initState();
    _setupNotificationHandlers();
    DeepLinkService.instance.attach(router);
  }

  @override
  void dispose() {
    DeepLinkService.instance.dispose();
    super.dispose();
  }

  void _setupNotificationHandlers() {
    // Handle notification taps when app is in foreground
    ref.read(notificationServiceProvider).onNotificationTap = (notification) {
      final route = notification.route;
      if (route != null) {
        router.push(route);
      }
    };

    // Handle notification taps when app is opened from terminated state
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        _handleNotificationMessage(message);
      }
    });

    // Handle notification taps when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationMessage);

    // Foreground messages are handled by NotificationService._handleForegroundMessage
    // which shows a local notification via flutter_local_notifications.
  }

  void _handleNotificationMessage(RemoteMessage message) {
    final notification = AppNotification.fromRemoteMessage(message);
    final route = notification.route;
    if (route != null) {
      // Small delay to ensure router is ready
      Future.delayed(const Duration(milliseconds: 100), () {
        router.push(route);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return AuthSessionListener(
      child: BiometricLockScreen(
        child: ConnectivityBanner(
          child: MaterialApp.router(
            title: 'Blitz',
            theme: appTheme,
            darkTheme: darkAppTheme,
            themeMode: themeMode,
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          ),
        ),
      ),
    );
  }
}
