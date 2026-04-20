import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import '../features/blitz/presentation/screens/blitz_tab_screen.dart';
import '../features/blitz/presentation/screens/group_consensus_screen.dart';
import '../features/blitz/presentation/screens/match_celebration_screen.dart';
import '../features/chat/presentation/screens/chat_conversation_screen.dart';
import '../features/chat/presentation/screens/chats_list_screen.dart';
import '../features/friends/presentation/screens/add_friend_screen.dart';
import '../features/friends/presentation/screens/friends_screen.dart';
import '../features/groups/presentation/screens/create_group_screen.dart';
import '../features/groups/presentation/screens/edit_group_screen.dart';
import '../features/groups/presentation/screens/group_detail_screen.dart';
import '../features/groups/presentation/screens/groups_list_screen.dart';
import '../features/groups/presentation/screens/join_by_code_screen.dart';
import '../features/heat_map/presentation/screens/heat_map_screen.dart';
import '../features/heat_map/presentation/screens/heat_map_premium_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/matches/presentation/screens/create_meetup_plan_screen.dart';
import '../features/matches/presentation/screens/match_detail_screen.dart';
import '../features/memories/presentation/screens/add_memory_screen.dart';
import '../features/memories/presentation/screens/memories_screen.dart';
import '../features/memories/presentation/screens/memories_timeline_screen.dart';
import '../features/premium/presentation/screens/premium_screen.dart';
import '../features/premium/presentation/screens/detailed_stats_screen.dart';
import '../features/premium/presentation/screens/premium_onboarding_screen.dart';
import '../features/premium/presentation/screens/subscription_success_screen.dart';
import '../features/solo/presentation/screens/solo_mode_screen.dart';
import '../features/solo/presentation/screens/solo_match_celebration_screen.dart';
import '../features/solo/presentation/screens/coordination_room_screen.dart';
import '../features/solo/presentation/screens/sent_connections_screen.dart';
import '../features/matches/presentation/screens/matches_screen.dart';
import '../features/notifications/presentation/screens/notifications_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/profile/presentation/screens/edit_profile_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/profile/presentation/screens/user_profile_view_screen.dart';
import '../features/profile/presentation/screens/legal_screen.dart';
import '../features/profile/presentation/screens/blocked_users_screen.dart';
import '../features/profile/presentation/screens/settings_screen.dart';
import '../features/profile_setup/presentation/screens/profile_setup_screen.dart';
import 'shell.dart';

class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier() {
    _sub = FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<User?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final _authNotifier = _AuthChangeNotifier();
final _analytics = FirebaseAnalytics.instance;

final router = GoRouter(
  observers: [FirebaseAnalyticsObserver(analytics: _analytics)],
  refreshListenable: _authNotifier,
  redirect: (context, state) {
    final isLoggedIn = FirebaseAuth.instance.currentUser != null;
    final raw = state.uri.toString();

    // Normalize cold-start deep links that arrive as full URIs
    // (squadup://subscription/success → /subscription/success). Flutter's
    // default deep-link pipeline hands GoRouter the raw URI before
    // DeepLinkService gets a chance to strip the scheme.
    if (raw.startsWith('squadup:') || state.uri.scheme == 'squadup') {
      final host = state.uri.host.toLowerCase();
      final firstSeg = state.uri.pathSegments.isNotEmpty
          ? state.uri.pathSegments.first.toLowerCase()
          : '';
      // Tolerate "susc..." typo from misconfigured Stripe dashboards.
      if (host.contains('subs') || host.contains('susc')) {
        if (firstSeg == 'cancel') return '/subscription/cancel';
        return '/subscription/success';
      }
      return isLoggedIn ? '/home' : '/';
    }

    final loc = state.matchedLocation;
    const authRoutes = ['/', '/login', '/register'];
    final isOnAuthRoute = authRoutes.contains(loc);

    // Not logged in and trying to access a protected route → welcome
    if (!isLoggedIn && !isOnAuthRoute) return '/';

    // Logged in and on an auth route → go straight to home
    if (isLoggedIn && isOnAuthRoute) {
      return '/home';
    }

    return null;
  },
  routes: [
    // Auth routes (unauthenticated)
    GoRoute(
      path: '/',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),

    // Onboarding (post-registration, authenticated)
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),

    // Profile setup (after onboarding, pick interests)
    GoRoute(
      path: '/profile-setup',
      builder: (context, state) => const ProfileSetupScreen(),
    ),

    // Friends (pushed screens, no bottom nav)
    GoRoute(
      path: '/friends',
      builder: (context, state) => const FriendsScreen(),
    ),
    GoRoute(
      path: '/friends/add',
      builder: (context, state) => const AddFriendScreen(),
    ),

    // Groups (pushed screens, no bottom nav)
    GoRoute(
      path: '/groups',
      builder: (context, state) => const GroupsListScreen(),
    ),
    GoRoute(
      path: '/groups/create',
      builder: (context, state) => const CreateGroupScreen(),
    ),
    GoRoute(
      path: '/groups/join',
      builder: (context, state) {
        final code = state.uri.queryParameters['code'];
        return JoinByCodeScreen(initialCode: code);
      },
    ),
    GoRoute(
      path: '/groups/:id',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return CustomTransitionPage(
          key: state.pageKey,
          child: GroupDetailScreen(groupId: id),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return SlideTransition(
              position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
              child: FadeTransition(opacity: curved, child: child),
            );
          },
        );
      },
    ),
    GoRoute(
      path: '/groups/:id/edit',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return MaterialPage(child: EditGroupScreen(groupId: id));
      },
    ),

    // Notifications
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationsScreen(),
    ),

    // Blitz routes (pushed screens, no bottom nav)
    // Legacy path — BlitzLiveScreen is rendered by BlitzTabScreen based on
    // activeBlitzProvider, not via a parameterized route. Any leftover push
    // to /blitz/live/:id lands on the Blitz tab instead of crashing.
    GoRoute(
      path: '/blitz/live/:id',
      redirect: (_, _) => '/blitz',
    ),
    GoRoute(
      path: '/blitz/consensus/:interactionId',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['interactionId'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return MaterialPage(child: GroupConsensusScreen(interactionId: id));
      },
    ),
    GoRoute(
      path: '/blitz/match/:matchId',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['matchId'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return CustomTransitionPage(
          key: state.pageKey,
          child: MatchCelebrationScreen(matchId: id),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return ScaleTransition(
              scale: Tween(begin: 0.8, end: 1.0).animate(curved),
              child: FadeTransition(opacity: curved, child: child),
            );
          },
        );
      },
    ),

    // Match detail (pushed screen, no bottom nav)
    GoRoute(
      path: '/matches/:id',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return CustomTransitionPage(
          key: state.pageKey,
          child: MatchDetailScreen(matchId: id),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return SlideTransition(
              position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
              child: FadeTransition(opacity: curved, child: child),
            );
          },
        );
      },
    ),

    // Plan meetup for a match
    GoRoute(
      path: '/matches/:id/plan-meetup',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return MaterialPage(child: CreateMeetupPlanScreen(matchId: id));
      },
    ),

    // Standalone memories screen (with match selector)
    GoRoute(
      path: '/memories',
      builder: (context, state) => const MemoriesScreen(),
    ),

    // Memories timeline for a match
    GoRoute(
      path: '/matches/:id/memories',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        final matchName = state.uri.queryParameters['name'];
        return MaterialPage(child: MemoriesTimelineScreen(matchId: id, matchName: matchName));
      },
    ),

    // Add memory to a match
    GoRoute(
      path: '/matches/:id/add-memory',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        final matchName = state.uri.queryParameters['name'];
        return MaterialPage(child: AddMemoryScreen(matchId: id, matchName: matchName));
      },
    ),

    // View another user's profile (read-only)
    GoRoute(
      path: '/user/:userId',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['userId'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return MaterialPage(child: UserProfileViewScreen(userId: id));
      },
    ),

    // Profile edit
    GoRoute(
      path: '/profile/edit',
      builder: (context, state) => const EditProfileScreen(),
    ),

    // Settings
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),

    // Blocked users
    GoRoute(
      path: '/settings/blocked',
      builder: (context, state) => const BlockedUsersScreen(),
    ),

    // Legal
    GoRoute(
      path: '/terms',
      builder: (context, state) => LegalScreen.termsOfService(),
    ),
    GoRoute(
      path: '/privacy',
      builder: (context, state) => LegalScreen.privacyPolicy(),
    ),

    // Solo Mode
    GoRoute(
      path: '/solo',
      builder: (context, state) => const SoloModeScreen(),
    ),
    GoRoute(
      path: '/solo/coordination/:matchId',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['matchId'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        return MaterialPage(child: CoordinationRoomScreen(soloMatchId: id));
      },
    ),
    GoRoute(
      path: '/solo/connections',
      builder: (context, state) => const SentConnectionsScreen(),
    ),
    GoRoute(
      path: '/solo/match/:soloMatchId',
      pageBuilder: (context, state) {
        return CustomTransitionPage(
          key: state.pageKey,
          child: const SoloMatchCelebrationScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return ScaleTransition(
              scale: Tween(begin: 0.8, end: 1.0).animate(curved),
              child: FadeTransition(opacity: curved, child: child),
            );
          },
        );
      },
    ),

    // Premium
    GoRoute(
      path: '/premium',
      builder: (context, state) => const PremiumScreen(),
    ),

    // Premium onboarding (post-checkout walkthrough)
    GoRoute(
      path: '/premium/onboarding',
      builder: (context, state) => const PremiumOnboardingScreen(),
    ),

    // Detailed stats (premium)
    GoRoute(
      path: '/stats',
      builder: (context, state) => const DetailedStatsScreen(),
    ),

    // Subscription success (deep link from Stripe)
    GoRoute(
      path: '/subscription/success',
      builder: (context, state) => const SubscriptionSuccessScreen(),
    ),

    // Subscription cancel (deep link from Stripe - just go back to premium)
    GoRoute(
      path: '/subscription/cancel',
      redirect: (_, _) => '/premium',
    ),

    // Heat Map Premium (zone detail)
    GoRoute(
      path: '/heat-map/zone/:name',
      builder: (context, state) {
        final zoneName = Uri.decodeComponent(state.pathParameters['name'] ?? 'Zone');
        return HeatMapPremiumScreen(zoneName: zoneName);
      },
    ),

    // Chat routes
    GoRoute(
      path: '/chats',
      builder: (context, state) => const ChatsListScreen(),
    ),
    GoRoute(
      path: '/chat/:id',
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return MaterialPage(child: Scaffold(body: Center(child: Text('Invalid ID'))));
        }
        final title = state.uri.queryParameters['title'];
        final matchId = int.tryParse(state.uri.queryParameters['matchId'] ?? '');
        final isSolo = state.uri.queryParameters['isSolo'] == 'true';
        final soloMatchId =
            int.tryParse(state.uri.queryParameters['soloMatchId'] ?? '');
        return MaterialPage(
          child: ChatConversationScreen(
            chatId: id,
            chatTitle: title,
            matchId: matchId,
            isSolo: isSolo,
            soloMatchId: soloMatchId,
          ),
        );
      },
    ),

    // Main app with bottom navigation
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/matches',
              builder: (context, state) => const MatchesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/blitz',
              builder: (context, state) => const BlitzTabScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/heat-map',
              builder: (context, state) => const HeatMapScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
