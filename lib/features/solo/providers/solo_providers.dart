import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';
import '../../../shared/models/models.dart';

const _kSkippedUserIdsKey = 'solo_skipped_user_ids';
const _kSkippedUserExpiryKey = 'solo_skipped_user_expiry';
const Duration _kSkipTtl = Duration(days: 7);

/// Locally-skipped user IDs so refresh does not resurface them.
/// Backend only tracks likes; skips live here.
class SkippedUsersNotifier extends AsyncNotifier<Set<int>> {
  @override
  Future<Set<int>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryMillis = prefs.getInt(_kSkippedUserExpiryKey) ?? 0;
    if (expiryMillis > 0 &&
        DateTime.now().millisecondsSinceEpoch > expiryMillis) {
      await prefs.remove(_kSkippedUserIdsKey);
      await prefs.remove(_kSkippedUserExpiryKey);
      return <int>{};
    }
    final list = prefs.getStringList(_kSkippedUserIdsKey) ?? const [];
    return list.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> skip(int userId) async {
    final current = state.valueOrNull ?? <int>{};
    final next = {...current, userId};
    state = AsyncValue.data(next);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kSkippedUserIdsKey,
      next.map((e) => e.toString()).toList(),
    );
    final expiry = DateTime.now().add(_kSkipTtl).millisecondsSinceEpoch;
    await prefs.setInt(_kSkippedUserExpiryKey, expiry);
  }

  Future<void> clear() async {
    state = const AsyncValue.data(<int>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSkippedUserIdsKey);
    await prefs.remove(_kSkippedUserExpiryKey);
  }

  Future<void> unskip(int userId) async {
    final current = state.valueOrNull ?? <int>{};
    if (!current.contains(userId)) return;
    final next = {...current}..remove(userId);
    state = AsyncValue.data(next);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kSkippedUserIdsKey,
      next.map((e) => e.toString()).toList(),
    );
  }
}

final skippedUsersProvider =
    AsyncNotifierProvider<SkippedUsersNotifier, Set<int>>(
        SkippedUsersNotifier.new);

/// Discoverable users for Solo Mode swiping, filtered by locally skipped IDs.
final discoverableUsersProvider =
    FutureProvider<List<DiscoverableUserModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final skipped = await ref.watch(skippedUsersProvider.future);
  final users = await api.getDiscoverableUsers();
  if (skipped.isEmpty) return users;
  return users.where((u) => !skipped.contains(u.id)).toList();
});

/// Current swipe index in the Solo Mode card stack.
final soloSwipeIndexProvider = StateProvider<int>((ref) => 0);

/// The most recent Solo Mode mutual match user (for celebration display).
final recentSoloMatchUserProvider =
    StateProvider<DiscoverableUserModel?>((ref) => null);

/// The active SoloMatch ID from the most recent mutual match.
final activeSoloMatchIdProvider = StateProvider<int?>((ref) => null);

/// The Chat ID created when the most recent Solo Mode mutual match happened.
final activeSoloMatchChatIdProvider = StateProvider<int?>((ref) => null);

/// Solo matches filtered by status and direction.
final soloMatchesProvider = FutureProvider.autoDispose.family<List<SoloMatchModel>,
    ({String? status, String? direction})>((ref, params) async {
  final api = ref.watch(apiClientProvider);
  return api.getSoloMatches(status: params.status, direction: params.direction);
});

/// Single solo match detail by ID.
final soloMatchDetailProvider =
    FutureProvider.autoDispose.family<SoloMatchModel, int>((ref, id) async {
  final api = ref.watch(apiClientProvider);
  return api.getSoloMatch(id);
});

/// Coordination state for a solo match by coordination ID.
final coordinationProvider =
    FutureProvider.autoDispose.family<SoloCoordinationModel, int>((ref, id) async {
  final api = ref.watch(apiClientProvider);
  return api.getCoordination(id);
});

/// @deprecated Use [recentSoloMatchUserProvider] instead.
/// Kept for backward compatibility during migration.
final recentSoloMatchProvider =
    StateProvider<DiscoverableUserModel?>((ref) => null);

/// Enriched solo match with resolved partner data.
class EnrichedSoloMatch {
  final SoloMatchModel match;
  final UserModel? partner;
  final ProfileModel? partnerProfile;

  const EnrichedSoloMatch({
    required this.match,
    this.partner,
    this.partnerProfile,
  });

  String get partnerName => partner?.fullName ?? 'Usuario';
  String get partnerInitials => partner?.initials ?? '?';
  int? get partnerId => partner?.id;
}

/// Matched solo connections with resolved partner user data.
///
/// Uses inline `user_a_name` / `user_b_name` / `user_a_photo` / `user_b_photo`
/// from the SoloMatch serializer to avoid N+1 user lookups.
final enrichedSoloMatchesProvider =
    FutureProvider<List<EnrichedSoloMatch>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final currentUser = await ref.watch(currentUserProvider.future);
  if (currentUser == null) return [];

  // Fetch all active solo connections (matched + coordinating + ready)
  final matched = await api.getSoloMatches(status: 'matched');
  final coordinating = await api.getSoloMatches(status: 'coordinating');
  final ready = await api.getSoloMatches(status: 'ready');
  final soloMatches = [...matched, ...coordinating, ...ready];
  final enriched = <EnrichedSoloMatch>[];

  for (final solo in soloMatches) {
    final isUserA = solo.userA == currentUser.url;

    // Build partner UserModel from inline serializer fields
    final partnerName = isUserA ? solo.userBName : solo.userAName;
    final partnerPhoto = isUserA ? solo.userBPhoto : solo.userAPhoto;
    final nameParts = (partnerName ?? '').split(' ');
    final firstName = nameParts.isNotEmpty ? nameParts.first : '';
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    final partner = UserModel(
      firstName: firstName,
      lastName: lastName,
      email: '',
      profilePhoto: (partnerPhoto?.isNotEmpty == true) ? partnerPhoto : null,
    );

    enriched.add(EnrichedSoloMatch(
      match: solo,
      partner: partner,
    ));
  }

  return enriched;
});
