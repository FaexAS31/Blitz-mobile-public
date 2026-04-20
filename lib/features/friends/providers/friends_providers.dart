import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/models.dart';

/// A friend with resolved user + profile data for display.
class FriendDisplay {
  final FriendshipModel friendship;
  final UserModel user;
  final ProfileModel? profile;

  FriendDisplay({
    required this.friendship,
    required this.user,
    this.profile,
  });

  String get name => user.fullName;
  String get initials => user.initials;
  String get email => user.email;
  List<String> get interests => profile?.interests ?? [];
  String? get profilePhoto => user.profilePhoto;
  FriendshipSource get source => friendship.source;
  bool get isSolo => source == FriendshipSource.solo;
  String? get bio => profile?.bio;
  int? get age => profile?.age;
  String? get gender => profile?.gender;

  Color get avatarColor {
    final colors = [
      AppColors.accentGreen,
      AppColors.accentIndigo,
      AppColors.accentCoral,
      AppColors.accentYellow,
    ];
    return colors[(user.id ?? name.hashCode) % colors.length];
  }
}

/// Fetches all friendships and enriches them with user data.
/// Returns a record of (accepted friends, pending incoming requests).
///
/// Uses inline `user_from_detail` / `user_to_detail` from the friendship
/// serializer to avoid N+1 user lookups (which fail due to the UserViewSet
/// security restriction that limits users to only see their own profile).
final enrichedFriendsProvider =
    FutureProvider<({List<FriendDisplay> friends, List<FriendDisplay> requests})>((ref) async {
  final api = ref.read(apiClientProvider);
  final currentUser = await ref.read(currentUserProvider.future);
  if (currentUser == null) return (friends: <FriendDisplay>[], requests: <FriendDisplay>[]);

  final allFriendships = await api.getFriendships();

  final friends = <FriendDisplay>[];
  final requests = <FriendDisplay>[];

  for (final fs in allFriendships) {
    // Determine which user is "the other person"
    final isFromMe = fs.userFrom == currentUser.url;
    final isToMe = fs.userTo == currentUser.url;

    if (!isFromMe && !isToMe) continue;

    // Use inline detail from the serializer
    final otherDetail = isFromMe ? fs.userToDetail : fs.userFromDetail;
    if (otherDetail == null) continue;

    final otherUserUrl = isFromMe ? fs.userTo : fs.userFrom;

    // Build a UserModel from the inline detail
    final otherUser = UserModel(
      id: otherDetail.id,
      url: otherUserUrl,
      firstName: otherDetail.firstName,
      lastName: otherDetail.lastName,
      email: otherDetail.email,
      profilePhoto: otherDetail.profilePhoto,
    );

    // Profile (bio/interests/age) is fetched lazily by the detail sheet via
    // [friendProfileProvider] — doing it here caused one extra request per
    // friend on every list rebuild.
    final display = FriendDisplay(
      friendship: fs,
      user: otherUser,
    );

    if (fs.status == FriendshipStatus.accepted) {
      friends.add(display);
    } else if (fs.status == FriendshipStatus.pending && isToMe) {
      // Incoming request - someone sent me a request
      requests.add(display);
    }
  }

  return (friends: friends, requests: requests);
});

/// Lazy profile lookup for a single friend. Used by the detail sheet so the
/// list view doesn't fan out N requests.
final friendProfileProvider =
    FutureProvider.autoDispose.family<ProfileModel?, String>((ref, userUrl) async {
  final api = ref.watch(apiClientProvider);
  try {
    return await api.getProfileForUser(userUrl);
  } catch (_) {
    return null;
  }
});

/// Search users by email, phone, or name to send friend requests.
final userSearchProvider =
    FutureProvider.autoDispose.family<List<UserSearchResult>, String>((ref, query) async {
  if (query.trim().length < 2) return [];
  final api = ref.watch(apiClientProvider);
  try {
    return await api.searchUsersForFriend(query);
  } catch (_) {
    return [];
  }
});

/// Manages friend request actions.
class FriendsNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> sendRequest(String targetUserUrl) async {
    final api = ref.read(apiClientProvider);
    final currentUser = await ref.read(currentUserProvider.future);
    if (currentUser?.url == null) return false;

    try {
      await api.createFriendship(
        userFromUrl: currentUser!.url!,
        userToUrl: targetUserUrl,
      );
      ref.invalidate(enrichedFriendsProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Send friend request by searching for email, phone, or name.
  /// Returns: 'success', 'not_found', 'already_friends', or 'error'
  Future<String> sendRequestByQuery(String query) async {
    final api = ref.read(apiClientProvider);
    final currentUser = await ref.read(currentUserProvider.future);
    if (currentUser?.url == null) return 'error';

    try {
      // Search for user by query (email, phone, or name)
      final results = await api.searchUsersForFriend(query);
      if (results.isEmpty) return 'not_found';

      // Use the first exact match (prefer email/phone exact match)
      final target = results.first;

      await api.createFriendship(
        userFromUrl: currentUser!.url!,
        userToUrl: target.url,
      );
      ref.invalidate(enrichedFriendsProvider);
      return 'success';
    } catch (e) {
      // Check if it's a "already exists" error
      if (e.toString().contains('already') || e.toString().contains('exists')) {
        return 'already_friends';
      }
      return 'error';
    }
  }

  /// Legacy method - kept for compatibility
  Future<bool> sendRequestByEmail(String email) async {
    final result = await sendRequestByQuery(email);
    return result == 'success';
  }

  Future<bool> acceptRequest(FriendshipModel friendship) async {
    if (friendship.url == null) return false;
    final api = ref.read(apiClientProvider);
    try {
      await api.updateFriendship(friendship.url!, status: 'accepted');
      ref.invalidate(enrichedFriendsProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> declineRequest(FriendshipModel friendship) async {
    if (friendship.url == null) return false;
    final api = ref.read(apiClientProvider);
    try {
      await api.updateFriendship(friendship.url!, status: 'rejected');
      ref.invalidate(enrichedFriendsProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> removeFriend(FriendshipModel friendship) async {
    if (friendship.url == null) return false;
    final api = ref.read(apiClientProvider);
    try {
      await api.deleteFriendship(friendship.url!);
      ref.invalidate(enrichedFriendsProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> blockUser(FriendshipModel friendship) async {
    if (friendship.url == null) return false;
    final api = ref.read(apiClientProvider);
    try {
      // Update friendship status to 'blocked'
      await api.updateFriendship(friendship.url!, status: 'blocked');
      ref.invalidate(enrichedFriendsProvider);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final friendsNotifierProvider =
    AsyncNotifierProvider<FriendsNotifier, void>(FriendsNotifier.new);

/// Provider that returns blocked users (friendships where status == blocked
/// and current user is the one who blocked).
final blockedUsersProvider = FutureProvider<List<FriendDisplay>>((ref) async {
  final api = ref.read(apiClientProvider);
  final currentUser = await ref.read(currentUserProvider.future);
  if (currentUser == null) return [];

  final allFriendships = await api.getFriendships();
  final blocked = <FriendDisplay>[];

  for (final fs in allFriendships) {
    if (fs.status != FriendshipStatus.blocked) continue;
    // Only show users that I blocked (userFrom == me)
    final isFromMe = fs.userFrom == currentUser.url;
    if (!isFromMe) continue;

    final otherDetail = fs.userToDetail;
    if (otherDetail == null) continue;

    final otherUser = UserModel(
      id: otherDetail.id,
      firstName: otherDetail.firstName,
      lastName: otherDetail.lastName,
      email: otherDetail.email,
      profilePhoto: otherDetail.profilePhoto,
    );

    blocked.add(FriendDisplay(
      friendship: fs,
      user: otherUser,
    ));
  }

  return blocked;
});

/// Unblock a user by deleting the friendship record.
Future<bool> unblockUser(WidgetRef ref, FriendshipModel friendship) async {
  if (friendship.url == null) return false;
  final api = ref.read(apiClientProvider);
  try {
    await api.deleteFriendship(friendship.url!);
    ref.invalidate(enrichedFriendsProvider);
    ref.invalidate(blockedUsersProvider);
    return true;
  } catch (_) {
    return false;
  }
}
