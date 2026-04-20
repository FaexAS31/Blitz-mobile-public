import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/models/models.dart';
import '../../friends/providers/friends_providers.dart';

/// Manages group CRUD actions.
class GroupsNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Creates a group and adds the creator + selected friends as members.
  /// Groups require at least 2 members (creator + 1 friend).
  /// Returns the created group on success.
  /// Throws [AppException] on failure.
  Future<GroupModel> createGroup({
    required String name,
    String? description,
    required List<FriendDisplay> selectedMembers,
  }) async {
    if (selectedMembers.isEmpty) {
      throw const ValidationException(
        message: 'Groups need at least 2 members. Add a friend to continue.',
      );
    }

    final api = ref.read(apiClientProvider);
    final currentUser = await ref.read(currentUserProvider.future);

    if (currentUser?.url == null) {
      throw const AuthException(
        message: 'Please log in to create a group.',
        requiresReauth: true,
      );
    }

    // 1. Create the group
    final group = await api.createGroup(
      name: name,
      description: description,
      creatorUrl: currentUser!.url!,
    );

    if (group.url == null) {
      throw const ServerException(
        message: 'Group created but missing URL. Please refresh.',
      );
    }

    // 2. Add selected friends as members (continue on individual failures)
    // Note: backend perform_create already adds the creator as admin
    final failedMembers = <String>[];
    for (final friend in selectedMembers) {
      try {
        await api.createGroupMembership(
          userUrl: friend.user.url!,
          groupUrl: group.url!,
          role: 'member',
        );
      } catch (e) {
        failedMembers.add(friend.name);
        debugPrint('Failed to add member ${friend.name}: $e');
      }
    }

    // Refresh groups list
    ref.invalidate(userGroupsProvider);

    // If some members failed, log but don't fail the whole operation
    if (failedMembers.isNotEmpty) {
      debugPrint('Some members could not be added: ${failedMembers.join(", ")}');
    }

    return group;
  }

  /// Updates an existing group.
  /// Throws [AppException] on failure.
  Future<GroupModel> updateGroup({
    required String groupUrl,
    String? name,
    String? description,
  }) async {
    final api = ref.read(apiClientProvider);
    final group = await api.updateGroup(groupUrl, name: name, description: description);
    ref.invalidate(userGroupsProvider);
    return group;
  }

  /// Deletes a group.
  /// Throws [AppException] on failure.
  Future<void> deleteGroup(String groupUrl) async {
    final api = ref.read(apiClientProvider);
    await api.deleteGroup(groupUrl);
    ref.invalidate(userGroupsProvider);
  }

  /// Removes a member from a group.
  /// Throws [AppException] on failure.
  Future<void> removeMember(String membershipUrl) async {
    final api = ref.read(apiClientProvider);
    await api.deleteGroupMembership(membershipUrl);
  }

  /// Current user leaves a group.
  /// Throws [AppException] on failure.
  Future<void> leaveGroup(String groupUrl) async {
    final api = ref.read(apiClientProvider);
    final currentUser = await ref.read(currentUserProvider.future);

    if (currentUser?.url == null) {
      throw const AuthException(
        message: 'Please log in to leave a group.',
        requiresReauth: true,
      );
    }

    // Find the user's membership
    final memberships = await api.getGroupMemberships(
      groupUrl: groupUrl,
      userUrl: currentUser!.url,
    );

    final myMembership = memberships.firstOrNull;
    if (myMembership?.url == null) {
      throw const NotFoundException(
        message: 'You are not a member of this group.',
        resourceType: 'membership',
      );
    }

    await api.deleteGroupMembership(myMembership!.url!);
    ref.invalidate(userGroupsProvider);
  }
}

final groupsNotifierProvider =
    AsyncNotifierProvider<GroupsNotifier, void>(GroupsNotifier.new);

/// Fetches a single group by ID using the direct endpoint.
/// Returns null if not found (doesn't throw for 404).
final groupDetailProvider =
    FutureProvider.autoDispose.family<GroupModel?, int>((ref, groupId) async {
  final api = ref.watch(apiClientProvider);
  try {
    return await api.getGroupById(groupId);
  } catch (_) {
    return null;
  }
});

/// Fetches a single group by URL.
final groupByUrlProvider =
    FutureProvider.autoDispose.family<GroupModel, String>((ref, groupUrl) async {
  final api = ref.watch(apiClientProvider);
  return api.getGroup(groupUrl);
});

/// Fetches members of a group (with resolved user data).
/// Uses inline user_detail from backend (single query, no N+1).
final groupMembersProvider =
    FutureProvider.autoDispose.family<List<({UserModel user, GroupMembershipModel membership})>, String>(
        (ref, groupUrl) async {
  final api = ref.watch(apiClientProvider);
  return api.getGroupMembersWithUsers(groupUrl);
});

/// Provider to check if current user is admin of a group.
final isGroupAdminProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, groupUrl) async {
  final api = ref.watch(apiClientProvider);
  final currentUser = await ref.watch(currentUserProvider.future);

  if (currentUser?.url == null) return false;

  final memberships = await api.getGroupMemberships(
    groupUrl: groupUrl,
    userUrl: currentUser!.url,
  );

  final myMembership = memberships.firstOrNull;
  return myMembership?.isAdmin == true;
});
