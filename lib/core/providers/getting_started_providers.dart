import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

/// Tracks "Get Started" checklist completion for new users.
/// Watches existing providers — no new API calls.
class GettingStartedState {
  final bool hasCompletedProfile;
  final bool hasFriends;
  final bool hasGroups;

  const GettingStartedState({
    this.hasCompletedProfile = false,
    this.hasFriends = false,
    this.hasGroups = false,
  });

  int get completedSteps =>
      (hasCompletedProfile ? 1 : 0) +
      (hasFriends ? 1 : 0) +
      (hasGroups ? 1 : 0);

  bool get isComplete => completedSteps == 3;
}

/// Provider that derives checklist state from existing data providers.
final gettingStartedProvider = Provider<GettingStartedState>((ref) {
  final profile = ref.watch(currentProfileProvider).valueOrNull;
  final friends = ref.watch(friendshipsProvider).valueOrNull;
  final groups = ref.watch(userGroupsProvider).valueOrNull;

  return GettingStartedState(
    hasCompletedProfile: profile != null && profile.interests.isNotEmpty,
    hasFriends: friends != null && friends.isNotEmpty,
    hasGroups: groups != null && groups.isNotEmpty,
  );
});
