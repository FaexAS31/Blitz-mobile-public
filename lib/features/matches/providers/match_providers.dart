import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/retry_helper.dart';
import '../../../shared/models/models.dart';
import '../../blitz/providers/blitz_providers.dart';

/// Helper to build API URLs from IDs.
String _matchUrl(int matchId) => '${ApiConstants.baseUrl}/matches/$matchId/';

/// All matches for the current user (from any of their blitzes).
final userMatchesProvider = FutureProvider<List<MatchModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(matchCacheProvider);

  // Try cache first
  List<MatchModel>? cached;
  try {
    cached = await cache.getAll();
  } catch (e) {
    debugPrint('[Cache] Error reading match cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getMatches(),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    final data = result.data ?? [];
    try {
      await cache.putAll(data);
    } catch (e) {
      debugPrint('[Cache] Error writing match cache: $e');
    }
    return data;
  }

  // API failed — return cached data if available
  if (cached != null && cached.isNotEmpty) {
    debugPrint('[Cache] Returning ${cached.length} cached matches (API failed)');
    return cached;
  }

  return [];
});

/// Active matches (pending, active, chatting status).
final activeMatchesProvider = FutureProvider<List<MatchModel>>((ref) async {
  final matches = await ref.watch(userMatchesProvider.future);
  return matches.where((m) => m.isActive).toList();
});

/// Past matches (past, expired, cancelled, met status).
final pastMatchesProvider = FutureProvider<List<MatchModel>>((ref) async {
  final matches = await ref.watch(userMatchesProvider.future);
  return matches.where((m) => !m.isActive).toList();
});

/// Single match by ID.
final matchDetailProvider =
    FutureProvider.autoDispose.family<MatchModel?, int>((ref, matchId) async {
  final api = ref.watch(apiClientProvider);

  final result = await retryWithBackoff(
    () => api.getMatch(_matchUrl(matchId)),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  return result.success ? result.data : null;
});

/// Match activities for a specific match.
final matchActivitiesProvider =
    FutureProvider.autoDispose.family<List<MatchActivityModel>, String>((ref, matchUrl) async {
  final api = ref.watch(apiClientProvider);

  try {
    return await api.getMatchActivities(matchUrl: matchUrl);
  } catch (_) {
    return [];
  }
});

/// Enriched match data with both groups' info.
class EnrichedMatch {
  final MatchModel match;
  final EnrichedBlitz? group1;
  final EnrichedBlitz? group2;
  final List<String> commonInterests;

  const EnrichedMatch({
    required this.match,
    this.group1,
    this.group2,
    this.commonInterests = const [],
  });

  /// Get the "other" group (not the current user's group).
  EnrichedBlitz? otherGroup(String? currentUserGroupUrl) {
    if (group1?.blitz.group == currentUserGroupUrl) return group2;
    return group1;
  }

  /// Combined name for display.
  String get displayName {
    final name1 = group1?.groupName ?? 'Group 1';
    final name2 = group2?.groupName ?? 'Group 2';
    return '$name1 & $name2';
  }

  /// Total member count.
  int get totalMembers {
    return (group1?.memberCount ?? 0) + (group2?.memberCount ?? 0);
  }
}

/// Enriched matches provider with full group data.
final enrichedMatchesProvider = FutureProvider<List<EnrichedMatch>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final matches = await ref.watch(userMatchesProvider.future);

  final enriched = await Future.wait(
    matches.map((match) async {
      EnrichedBlitz? group1;
      EnrichedBlitz? group2;
      List<String> commonInterests = [];

      try {
        // Fetch blitz 1 data
        if (match.blitz1 != null) {
          final blitz1 = await api.getBlitz(match.blitz1!);
          if (blitz1.group != null) {
            final group = await api.getGroup(blitz1.group!);
            final members = await api.getGroupMembersWithUsers(blitz1.group!);
            group1 = EnrichedBlitz(blitz: blitz1, group: group, members: members);
          } else {
            group1 = EnrichedBlitz(blitz: blitz1);
          }
        }

        // Fetch blitz 2 data
        if (match.blitz2 != null) {
          final blitz2 = await api.getBlitz(match.blitz2!);
          if (blitz2.group != null) {
            final group = await api.getGroup(blitz2.group!);
            final members = await api.getGroupMembersWithUsers(blitz2.group!);
            group2 = EnrichedBlitz(blitz: blitz2, group: group, members: members);
          } else {
            group2 = EnrichedBlitz(blitz: blitz2);
          }
        }

        // Calculate common interests
        if (group1 != null && group2 != null) {
          final interests1 = group1.combinedInterests.map((i) => i.toLowerCase()).toSet();
          final interests2 = group2.combinedInterests.map((i) => i.toLowerCase()).toSet();
          commonInterests = interests1.intersection(interests2).toList();
        }
      } catch (_) {
        // Continue with partial data
      }

      return EnrichedMatch(
        match: match,
        group1: group1,
        group2: group2,
        commonInterests: commonInterests,
      );
    }),
  );

  return enriched;
});

/// Single enriched match by ID.
///
/// Best-effort enrichment: the opponent group is not in the user's
/// GroupViewSet queryset (backend scopes groups to `members=user`), so
/// fetching its Group / memberships returns 404. Each sub-fetch is
/// guarded individually so the match screen still renders with whatever
/// the Match serializer itself provided (names, common_interests, etc).
final enrichedMatchDetailProvider =
    FutureProvider.autoDispose.family<EnrichedMatch?, int>((ref, matchId) async {
  final api = ref.watch(apiClientProvider);

  final MatchModel match;
  try {
    match = await api.getMatch(_matchUrl(matchId));
  } catch (_) {
    return null;
  }

  Future<EnrichedBlitz?> enrich(String? blitzUrl) async {
    if (blitzUrl == null) return null;
    BlitzModel? blitz;
    try {
      blitz = await api.getBlitz(blitzUrl);
    } catch (_) {
      return null;
    }
    if (blitz.group == null) return EnrichedBlitz(blitz: blitz);
    GroupModel? group;
    try {
      group = await api.getGroup(blitz.group!);
    } catch (_) {
      // Opponent group: 404 here is expected, fall through to blitz-only.
    }
    var members = const <({UserModel user, GroupMembershipModel membership})>[];
    try {
      members = await api.getGroupMembersWithUsers(blitz.group!);
    } catch (_) {
      // Opponent memberships: 404 expected; use blitz.membersPreview instead.
    }
    return EnrichedBlitz(blitz: blitz, group: group, members: members);
  }

  final results = await Future.wait([enrich(match.blitz1), enrich(match.blitz2)]);
  final group1 = results[0];
  final group2 = results[1];

  List<String> commonInterests = const [];
  if (group1 != null && group2 != null) {
    final i1 = group1.combinedInterests.map((i) => i.toLowerCase()).toSet();
    final i2 = group2.combinedInterests.map((i) => i.toLowerCase()).toSet();
    commonInterests = i1.intersection(i2).toList();
  }

  return EnrichedMatch(
    match: match,
    group1: group1,
    group2: group2,
    commonInterests: commonInterests,
  );
});
