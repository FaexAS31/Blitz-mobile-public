import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/location_service.dart';
import '../../../shared/models/models.dart';
import '../../heat_map/providers/heat_map_providers.dart';

/// Provider for the location service.
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Current user's active blitz session (if any).
///
/// Returns the active blitz of any group the user belongs to — not just
/// blitzes the user leads. A group can only have one active blitz at a
/// time, so any member of that group should see/participate in the live
/// session (otherwise the start screen looks dead when another member
/// already started one).
final activeBlitzProvider = FutureProvider<BlitzModel?>((ref) async {
  final api = ref.watch(apiClientProvider);
  final currentUser = await ref.watch(currentUserProvider.future);
  if (currentUser?.url == null) return null;

  try {
    final groups = await api.getGroups();
    BlitzModel? leaderBlitz;
    BlitzModel? memberBlitz;
    for (final group in groups) {
      if (group.url == null) continue;
      final blitz = await api.getActiveBlitzForGroup(group.url!);
      if (blitz == null) continue;
      if (blitz.leader == currentUser!.url) {
        leaderBlitz = blitz;
        break;
      }
      memberBlitz ??= blitz;
    }
    return leaderBlitz ?? memberBlitz;
  } catch (_) {
    return null;
  }
});

/// Groups where the current user is the leader (admin role).
final leaderGroupsProvider = FutureProvider<List<GroupModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final currentUser = await ref.watch(currentUserProvider.future);
  if (currentUser?.url == null) return [];

  try {
    final groups = await api.getGroups();
    // Filter groups where the user is the leader
    return groups.where((g) {
      final leaderData = g.leader;
      if (leaderData == null) return false;
      return leaderData['url'] == currentUser!.url;
    }).toList();
  } catch (_) {
    return [];
  }
});

/// All groups with their leader status for the current user.
final groupsWithLeaderStatusProvider =
    FutureProvider<List<({GroupModel group, bool isLeader})>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final currentUser = await ref.watch(currentUserProvider.future);
  if (currentUser?.url == null) return [];

  try {
    final groups = await api.getGroups();
    return groups.map((g) {
      final leaderData = g.leader;
      final isLeader = leaderData != null && leaderData['url'] == currentUser!.url;
      return (group: g, isLeader: isLeader);
    }).toList();
  } catch (_) {
    return [];
  }
});

/// Number of groups currently live nearby (for Home screen engagement signal).
final liveGroupsNearbyCountProvider = FutureProvider<int>((ref) async {
  final api = ref.watch(apiClientProvider);
  try {
    final blitzes = await api.getRecommendedBlitzes();
    return blitzes.length;
  } catch (_) {
    return 0;
  }
});

/// Discoverable blitzes (other groups' active sessions for swiping).
final discoverableBlitzesProvider =
    FutureProvider.autoDispose.family<List<BlitzModel>, String?>((ref, excludeGroupUrl) async {
  final api = ref.watch(apiClientProvider);

  try {
    return await api.getDiscoverableBlitzes(excludeGroupUrl: excludeGroupUrl);
  } catch (_) {
    return [];
  }
});

/// Blitz interactions that are pending consensus (for current user's group).
final pendingConsensusProvider =
    FutureProvider.autoDispose.family<List<BlitzInteractionModel>, String>((ref, blitzUrl) async {
  final api = ref.watch(apiClientProvider);

  try {
    final interactions = await api.getBlitzInteractions(fromBlitzUrl: blitzUrl);
    // Filter to only likes that require consensus and are pending
    return interactions
        .where((i) =>
            i.interactionType == BlitzInteractionType.like &&
            i.requiresConsensus &&
            i.consensusStatus == ConsensusStatus.pending)
        .toList();
  } catch (_) {
    return [];
  }
});

/// Votes for a specific interaction.
final interactionVotesProvider =
    FutureProvider.autoDispose.family<List<BlitzVoteModel>, String>((ref, interactionUrl) async {
  final api = ref.watch(apiClientProvider);

  try {
    return await api.getBlitzVotes(interactionUrl: interactionUrl);
  } catch (_) {
    return [];
  }
});

/// Single interaction details.
final blitzInteractionProvider =
    FutureProvider.autoDispose.family<BlitzInteractionModel?, String>((ref, interactionUrl) async {
  final api = ref.watch(apiClientProvider);

  try {
    return await api.getBlitzInteraction(interactionUrl);
  } catch (_) {
    return null;
  }
});

/// Enriched blitz data with group info for swipe cards.
///
/// `group`/`members` are populated when we have a full group fetch (e.g. for
/// the current user's own active blitz). For discoverable candidates we
/// rely exclusively on the inline fields embedded in the blitz serializer
/// (`group_name`, `member_count`, `members_preview`, ...) so we don't fan
/// out one `/groups/{id}/` + `/groupmemberships/?group=...` request per
/// card (which also 404s on opponent groups because of membership-based
/// permissions).
class EnrichedBlitz {
  final BlitzModel blitz;
  final GroupModel? group;
  final List<({UserModel user, GroupMembershipModel membership})> members;
  final int recommendationScore;

  const EnrichedBlitz({
    required this.blitz,
    this.group,
    this.members = const [],
    this.recommendationScore = 0,
  });

  /// Combined interests from all members (for display). Prefers full group
  /// data; falls back to the inline `group_interests` from the serializer.
  List<String> get combinedInterests {
    final g = group?.combinedInterests;
    if (g != null && g.isNotEmpty) return g;
    return blitz.groupInterests ?? const [];
  }

  /// Activity note from blitz (e.g., "Looking for coffee").
  String? get activityNote => blitz.activityType;

  /// Group name.
  String get groupName =>
      group?.name ?? blitz.groupName ?? 'Grupo';

  /// Member count.
  int get memberCount {
    if (members.isNotEmpty) return members.length;
    return blitz.memberCount ?? 0;
  }

  /// Synthetic member list used by swipe cards when we only have the
  /// serializer's `members_preview` (no full memberships fetched).
  List<({UserModel user, GroupMembershipModel membership})> get displayMembers {
    if (members.isNotEmpty) return members;
    final preview = blitz.membersPreview;
    if (preview == null || preview.isEmpty) return const [];
    return preview.map((m) {
      final user = UserModel(
        firstName: (m['first_name'] as String?) ?? '',
        lastName: '',
        email: '',
        profilePhoto: (m['profile_photo'] as String?)?.isNotEmpty == true
            ? m['profile_photo'] as String?
            : null,
      );
      return (user: user, membership: const GroupMembershipModel());
    }).toList();
  }
}

/// Enriched blitzes provider for swipe cards.
///
/// Uses backend recommendation scoring via `/api/blitzes/discoverable/`.
/// Assembles `EnrichedBlitz` directly from the inline fields returned by
/// the serializer — no per-blitz `getGroup` / `getGroupMembersWithUsers`
/// calls (previous implementation was N+1 and hammered the API, tripping
/// rate limiting and producing spurious 404s on opponent groups).
final enrichedDiscoverableBlitzesProvider =
    FutureProvider.autoDispose.family<List<EnrichedBlitz>, String?>((ref, excludeGroupUrl) async {
  final api = ref.watch(apiClientProvider);

  Iterable<EnrichedBlitz> buildFrom(Iterable<BlitzModel> blitzes) sync* {
    for (final blitz in blitzes) {
      if (blitz.group == null) continue;
      if (excludeGroupUrl != null && blitz.group == excludeGroupUrl) continue;
      final score = blitz.metadata?['recommendation_score'] as int? ?? 0;
      yield EnrichedBlitz(blitz: blitz, recommendationScore: score);
    }
  }

  try {
    final blitzes = await api.getRecommendedBlitzes();
    return buildFrom(blitzes).toList();
  } catch (_) {
    try {
      final blitzes = await api.getDiscoverableBlitzes(excludeGroupUrl: excludeGroupUrl);
      return buildFrom(blitzes).toList();
    } catch (_) {
      return const [];
    }
  }
});

/// Full group details for the floating header on the live Blitz screen.
/// Declared at top-level so it is stable across rebuilds — a `FutureProvider`
/// created inside `build()` is a fresh instance every frame and loops
/// forever.
final liveBlitzHeaderGroupProvider =
    FutureProvider.autoDispose.family<GroupModel?, String>((ref, groupUrl) async {
  final api = ref.watch(apiClientProvider);
  try {
    return await api.getGroup(groupUrl);
  } catch (_) {
    return null;
  }
});

/// Manages blitz session mutations (create, end, interact, vote).
class BlitzNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Activates a new blitz session for a group.
  /// Automatically gets current location and logs it for heat map.
  Future<BlitzModel?> activateBlitz({
    required String groupUrl,
    required int durationMinutes,
    List<String>? activityTypes,
    @Deprecated('Use activityTypes instead') String? activityNote,
    int minOpponentSize = 2,
    int? maxOpponentSize,
    String swipeMode = 'leader',
    Map<String, dynamic>? location,
  }) async {
    final api = ref.read(apiClientProvider);
    final locationService = ref.read(locationServiceProvider);
    final currentUser = await ref.read(currentUserProvider.future);
    if (currentUser?.url == null) return null;

    try {
      // Get current location for heat map (don't block if unavailable)
      Map<String, dynamic>? blitzLocation = location;
      if (blitzLocation == null) {
        final currentLocation = await locationService.getCurrentLocationMap();
        if (currentLocation != null) {
          blitzLocation = {
            'lat': currentLocation['lat'],
            'lng': currentLocation['lng'],
          };
        }
      }

      final blitz = await api.createBlitz(
        groupUrl: groupUrl,
        leaderUrl: currentUser!.url!,
        durationMinutes: durationMinutes,
        activityTypes: activityTypes,
        activityType: activityNote,
        minOpponentSize: minOpponentSize,
        maxOpponentSize: maxOpponentSize,
        swipeMode: swipeMode,
        location: blitzLocation,
      );

      // Log location for heat map (if we have location and blitz was created)
      if (blitzLocation != null && blitz.id != null) {
        try {
          await api.createLocationLog(
            latitude: (blitzLocation['lat'] as num).toDouble(),
            longitude: (blitzLocation['lng'] as num).toDouble(),
            eventType: 'blitz_start',
            blitzId: blitz.id,
          );
          debugPrint('Heat map: Logged blitz_start at ${blitzLocation['lat']}, ${blitzLocation['lng']}');
        } catch (e) {
          // Don't fail the blitz if logging fails
          debugPrint('Heat map: Failed to log location: $e');
        }
      }

      // Invalidate relevant providers
      ref.invalidate(activeBlitzProvider);
      ref.invalidate(discoverableBlitzesProvider);
      ref.invalidate(enrichedDiscoverableBlitzesProvider);
      ref.invalidate(heatMapDataProvider);
      ref.invalidate(zoneStatsProvider);

      return blitz;
    } catch (e, st) {
      debugPrint('activateBlitz failed: $e');
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  /// Ends (cancels) the current blitz session.
  Future<bool> endBlitz(String blitzUrl) async {
    final api = ref.read(apiClientProvider);

    try {
      await api.updateBlitz(blitzUrl, status: 'cancelled');

      ref.invalidate(activeBlitzProvider);
      ref.invalidate(discoverableBlitzesProvider);
      ref.invalidate(enrichedDiscoverableBlitzesProvider);

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Creates a like interaction (may require consensus).
  Future<BlitzInteractionModel?> likeBlitz({
    required String fromBlitzUrl,
    required String toBlitzUrl,
    bool requiresConsensus = true,
  }) async {
    final api = ref.read(apiClientProvider);

    try {
      final interaction = await api.createBlitzInteraction(
        fromBlitzUrl: fromBlitzUrl,
        toBlitzUrl: toBlitzUrl,
        interactionType: 'like',
        requiresConsensus: requiresConsensus,
      );

      ref.invalidate(pendingConsensusProvider);
      return interaction;
    } catch (_) {
      return null;
    }
  }

  /// Creates a skip interaction.
  Future<BlitzInteractionModel?> skipBlitz({
    required String fromBlitzUrl,
    required String toBlitzUrl,
  }) async {
    final api = ref.read(apiClientProvider);

    try {
      return await api.createBlitzInteraction(
        fromBlitzUrl: fromBlitzUrl,
        toBlitzUrl: toBlitzUrl,
        interactionType: 'skip',
        requiresConsensus: false,
      );
    } catch (_) {
      return null;
    }
  }

  /// Casts a vote on a pending consensus interaction.
  /// Returns the updated vote on success, null on failure.
  Future<BlitzVoteModel?> castVote({
    required String voteUrl,
    required bool approve,
  }) async {
    final api = ref.read(apiClientProvider);

    try {
      final vote = await api.updateBlitzVote(
        voteUrl,
        vote: approve ? 'approved' : 'rejected',
      );

      ref.invalidate(pendingConsensusProvider);
      ref.invalidate(interactionVotesProvider);

      return vote;
    } catch (e) {
      debugPrint('castVote failed: $e');
      return null;
    }
  }

  /// Checks if a match should be created after consensus approval.
  /// Returns the created MatchModel if mutual interest exists, null otherwise.
  Future<MatchModel?> checkAndCreateMatch({
    required String interactionUrl,
  }) async {
    final api = ref.read(apiClientProvider);

    try {
      // 1. Get interaction details
      final interaction = await api.getBlitzInteraction(interactionUrl);

      // 2. Verify consensus is approved
      if (interaction.consensusStatus != ConsensusStatus.approved) {
        return null;
      }

      final ourBlitzUrl = interaction.fromBlitz;
      final theirBlitzUrl = interaction.toBlitz;

      if (ourBlitzUrl == null || theirBlitzUrl == null) {
        return null;
      }

      // 3. Check if other group also liked us (mutual)
      final isMutual = await api.checkMutualLikeByUrl(
        ourBlitzUrl: ourBlitzUrl,
        theirBlitzUrl: theirBlitzUrl,
      );

      if (!isMutual) {
        return null;
      }

      // 4. Check if match already exists to avoid duplicates
      final existingMatches = await api.getMatches();
      final alreadyMatched = existingMatches.any((m) =>
          (m.blitz1 == ourBlitzUrl && m.blitz2 == theirBlitzUrl) ||
          (m.blitz1 == theirBlitzUrl && m.blitz2 == ourBlitzUrl));

      if (alreadyMatched) {
        // Return the existing match
        return existingMatches.firstWhere((m) =>
            (m.blitz1 == ourBlitzUrl && m.blitz2 == theirBlitzUrl) ||
            (m.blitz1 == theirBlitzUrl && m.blitz2 == ourBlitzUrl));
      }

      // 5. Create match via API
      final match = await api.createMatch(
        blitz1Url: ourBlitzUrl,
        blitz2Url: theirBlitzUrl,
      );

      // Invalidate match-related providers
      ref.invalidate(activeBlitzProvider);

      return match;
    } catch (_) {
      return null;
    }
  }

  /// Checks consensus status and returns true if all votes are approved.
  Future<bool> isConsensusComplete(String interactionUrl) async {
    final api = ref.read(apiClientProvider);

    try {
      final votes = await api.getBlitzVotes(interactionUrl: interactionUrl);

      // Check if all votes are in and all approved
      if (votes.isEmpty) return false;

      final allVoted = votes.every((v) => v.hasVoted);
      final allApproved = votes.every((v) => v.isApproved);

      return allVoted && allApproved;
    } catch (_) {
      return false;
    }
  }
}

final blitzNotifierProvider =
    AsyncNotifierProvider<BlitzNotifier, void>(BlitzNotifier.new);
