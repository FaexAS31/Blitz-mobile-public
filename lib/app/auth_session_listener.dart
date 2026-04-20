import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_service.dart';
import '../core/providers/app_providers.dart';
import '../core/providers/photo_providers.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/blitz/providers/blitz_providers.dart';
import '../features/chat/providers/chat_providers.dart';
import '../features/friends/providers/friends_providers.dart';
import '../features/groups/providers/groups_providers.dart';
import '../features/heat_map/providers/heat_map_providers.dart';
import '../features/matches/providers/match_providers.dart';
import '../features/solo/providers/solo_providers.dart';

/// Listens to Firebase auth changes and invalidates user-scoped Riverpod
/// providers + local Isar cache whenever the signed-in user changes.
///
/// Without this, switching accounts shows stale data from the previous
/// account until each provider naturally refreshes.
class AuthSessionListener extends ConsumerStatefulWidget {
  const AuthSessionListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AuthSessionListener> createState() =>
      _AuthSessionListenerState();
}

class _AuthSessionListenerState extends ConsumerState<AuthSessionListener> {
  String? _lastUid;

  @override
  void initState() {
    super.initState();
    _lastUid = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
      final newUid = next.valueOrNull?.uid;
      if (newUid == _lastUid) return;
      final previousUid = _lastUid;
      _lastUid = newUid;
      debugPrint('[AuthSession] uid change: $previousUid -> $newUid');
      _purgeUserSession(ref);
    });
    return widget.child;
  }
}

/// Invalidates every provider that holds user-scoped data and clears
/// the local cache. Safe to call on logout, login, or account switch.
void _purgeUserSession(WidgetRef ref) {
  // Local DB cache
  unawaited(DatabaseService.instance.clearAll());

  // Core / app-wide
  ref.invalidate(currentUserProvider);
  ref.invalidate(currentProfileProvider);
  ref.invalidate(friendshipsProvider);
  ref.invalidate(userGroupsProvider);
  ref.invalidate(notificationsProvider);
  ref.invalidate(subscriptionStatusProvider);
  ref.invalidate(userGalleryPhotosProvider);

  // Friends
  ref.invalidate(enrichedFriendsProvider);
  ref.invalidate(blockedUsersProvider);
  ref.invalidate(friendsNotifierProvider);

  // Groups
  ref.invalidate(groupsNotifierProvider);

  // Matches
  ref.invalidate(userMatchesProvider);
  ref.invalidate(activeMatchesProvider);
  ref.invalidate(pastMatchesProvider);
  ref.invalidate(enrichedMatchesProvider);

  // Blitz
  ref.invalidate(activeBlitzProvider);
  ref.invalidate(leaderGroupsProvider);
  ref.invalidate(groupsWithLeaderStatusProvider);
  ref.invalidate(liveGroupsNearbyCountProvider);
  ref.invalidate(discoverableBlitzesProvider);
  ref.invalidate(pendingConsensusProvider);
  ref.invalidate(enrichedDiscoverableBlitzesProvider);

  // Chat
  ref.invalidate(userChatsProvider);

  // Heat map
  ref.invalidate(heatMapDataProvider);
  ref.invalidate(userLocationProvider);
  ref.invalidate(zoneStatsProvider);
  ref.invalidate(heatMapSummaryProvider);

  // Solo Mode
  ref.invalidate(discoverableUsersProvider);
  ref.invalidate(recentSoloMatchUserProvider);
}
