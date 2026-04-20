import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../shared/models/meetup_plan_model.dart';
import '../../shared/models/models.dart';

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  /// Safely extracts a list from either a paginated DRF response
  /// ({"results": [...]}) or a raw list response ([...]).
  static List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) return data['results'] as List<dynamic>? ?? [];
    return [];
  }

  // ─── Current User helpers ───────────────────────────────────

  /// Returns the backend User record for the current authenticated user.
  /// Uses /users/me/ endpoint which auto-creates the user if needed.
  Future<UserModel?> getCurrentUser() async {
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser == null) return null;

    final response = await _dio.get('/users/me/');
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Returns the backend Profile for the given user URL.
  Future<ProfileModel?> getProfileForUser(String userUrl) async {
    final response = await _dio.get('/profiles/', queryParameters: {
      'user': userUrl,
    });

    final list = _extractList(response.data);
    if (list.isEmpty) return null;
    return ProfileModel.fromJson(list[0] as Map<String, dynamic>);
  }

  /// Updates the profile with new data.
  Future<ProfileModel> updateProfile(String profileUrl, Map<String, dynamic> data) async {
    final response = await _dio.patch(profileUrl, data: data);
    return ProfileModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Lazy-provisions a Profile for the given user URL when none exists.
  Future<ProfileModel> createProfileForUser(String userUrl) async {
    final response = await _dio.post('/profiles/', data: {'user': userUrl});
    return ProfileModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ─── Users ──────────────────────────────────────────────────

  Future<List<UserModel>> getUsers({String? search}) async {
    final params = <String, dynamic>{};
    if (search != null && search.isNotEmpty) params['search'] = search;

    final response = await _dio.get('/users/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<UserModel> getUser(String url) async {
    final response = await _dio.get(url);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Updates the user with new data (firstName, lastName, etc).
  Future<UserModel> updateUser(String userUrl, Map<String, dynamic> data) async {
    final response = await _dio.patch(userUrl, data: data);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Search users by email, phone, or name for adding friends.
  /// Returns limited public info only.
  Future<List<UserSearchResult>> searchUsersForFriend(String query) async {
    if (query.trim().length < 2) return [];

    final response = await _dio.get(
      '/users/search/',
      queryParameters: {'q': query.trim()},
    );

    final list = _extractList(response.data);
    return list
        .map((e) => UserSearchResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ─── Friendships ────────────────────────────────────────────

  Future<List<FriendshipModel>> getFriendships({String? userUrl, String? status}) async {
    final params = <String, dynamic>{};
    if (status != null) params['status'] = status;

    final response = await _dio.get('/friendships/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => FriendshipModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<FriendshipModel> createFriendship({
    required String userFromUrl,
    required String userToUrl,
  }) async {
    final response = await _dio.post('/friendships/', data: {
      'user_from': userFromUrl,
      'user_to': userToUrl,
      'status': 'pending',
    });
    return FriendshipModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<FriendshipModel> updateFriendship(String url, {required String status}) async {
    final response = await _dio.patch(url, data: {'status': status});
    return FriendshipModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteFriendship(String url) async {
    await _dio.delete(url);
  }

  // ─── Groups ─────────────────────────────────────────────────

  Future<List<GroupModel>> getGroups() async {
    final response = await _dio.get('/groups/');
    final list = _extractList(response.data);
    return list.map((e) => GroupModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GroupModel> getGroup(String url) async {
    final response = await _dio.get(url);
    return GroupModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Fetches a single group by its numeric ID.
  Future<GroupModel> getGroupById(int groupId) async {
    final response = await _dio.get('/groups/$groupId/');
    return GroupModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<GroupModel> createGroup({
    required String name,
    String? description,
    required String creatorUrl,
  }) async {
    final response = await _dio.post('/groups/', data: {
      'name': name,
      if (description != null) 'description': description,
      'creator': creatorUrl,
    });
    return GroupModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<GroupModel> updateGroup(String url, {String? name, String? description}) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (description != null) data['description'] = description;

    final response = await _dio.patch(url, data: data);
    return GroupModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteGroup(String url) async {
    await _dio.delete(url);
  }

  /// Invite specific friends to a group by their user IDs.
  Future<void> inviteMembers(int groupId, List<int> userIds) async {
    await _dio.post('/groups/$groupId/invite-members/', data: {
      'user_ids': userIds,
    });
  }

  // ─── Group Invite Codes ────────────────────────────────────

  /// Get the invite code for a group (must be a member).
  Future<GroupInviteInfo> getGroupInviteCode(int groupId) async {
    final response = await _dio.get('/groups/$groupId/invite-code/');
    return GroupInviteInfo.fromJson(response.data as Map<String, dynamic>);
  }

  /// Regenerate the invite code for a group (admin only).
  Future<GroupInviteInfo> regenerateGroupInviteCode(int groupId) async {
    final response = await _dio.post('/groups/$groupId/regenerate-invite/');
    return GroupInviteInfo.fromJson(response.data as Map<String, dynamic>);
  }

  /// Preview a group by invite code (without joining).
  Future<GroupPreview> previewGroupByInviteCode(String code) async {
    final response = await _dio.get('/groups/preview/', queryParameters: {'code': code});
    return GroupPreview.fromJson(response.data as Map<String, dynamic>);
  }

  /// Join a group using an invite code.
  Future<JoinGroupResult> joinGroupByInviteCode(String code) async {
    final response = await _dio.post('/groups/join/', data: {'code': code});
    return JoinGroupResult.fromJson(response.data as Map<String, dynamic>);
  }

  /// Accept a group invitation by its ID.
  Future<void> acceptGroupInvitation(int invitationId) async {
    await _dio.post('/groupinvitations/$invitationId/accept/');
  }

  /// Decline a group invitation by its ID.
  Future<void> declineGroupInvitation(int invitationId) async {
    await _dio.post('/groupinvitations/$invitationId/decline/');
  }

  // ─── Group Memberships ─────────────────────────────────────

  Future<List<GroupMembershipModel>> getGroupMemberships({String? groupUrl, String? userUrl}) async {
    final params = <String, dynamic>{};
    if (groupUrl != null) params['group'] = groupUrl;
    if (userUrl != null) params['user'] = userUrl;

    final response = await _dio.get('/groupmemberships/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => GroupMembershipModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GroupMembershipModel> createGroupMembership({
    required String userUrl,
    required String groupUrl,
    String role = 'admin',
  }) async {
    final response = await _dio.post('/groupmemberships/', data: {
      'user': userUrl,
      'group': groupUrl,
      'role': role,
    });
    return GroupMembershipModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteGroupMembership(String url) async {
    await _dio.delete(url);
  }

  // ─── Notifications ─────────────────────────────────────────

  Future<List<NotificationModel>> getNotifications({String? userUrl}) async {
    final params = <String, dynamic>{};

    final response = await _dio.get('/notifications/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> markNotificationRead(String url) async {
    await _dio.post('$url/mark-read/');
  }

  Future<void> markAllNotificationsRead() async {
    await _dio.post('/notifications/mark-all-read/');
  }

  Future<int> getUnreadNotificationCount() async {
    final response = await _dio.get('/notifications/unread-count/');
    return response.data['unread_count'] as int? ?? 0;
  }

  // ─── Device Tokens (FCM) ─────────────────────────────────────

  /// Register an FCM device token for push notifications.
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
    String? deviceId,
  }) async {
    await _dio.post('/devicetokens/register/', data: {
      'token': token,
      'platform': platform,
      if (deviceId != null) 'device_id': deviceId,
    });
  }

  /// Unregister a device token (logout/disable notifications).
  Future<void> unregisterDeviceToken(String token) async {
    await _dio.delete('/devicetokens/unregister/', data: {
      'token': token,
    });
  }

  // ─── Blitz Sessions ──────────────────────────────────────────

  /// Get all blitz sessions, optionally filtered by status.
  Future<List<BlitzModel>> getBlitzes({String? status, String? groupUrl}) async {
    final params = <String, dynamic>{};
    if (status != null) params['status'] = status;
    if (groupUrl != null) params['group'] = groupUrl;

    final response = await _dio.get('/blitzes/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => BlitzModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Get a single blitz by URL.
  Future<BlitzModel> getBlitz(String url) async {
    final response = await _dio.get(url);
    return BlitzModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Create a new blitz session.
  Future<BlitzModel> createBlitz({
    required String groupUrl,
    required String leaderUrl,
    required int durationMinutes,
    List<String>? activityTypes,
    @Deprecated('Use activityTypes instead') String? activityType,
    int minOpponentSize = 2,
    int? maxOpponentSize,
    String swipeMode = 'leader',
    Map<String, dynamic>? location,
  }) async {
    final expiresAt = DateTime.now().add(Duration(minutes: durationMinutes));

    // Backend write-only field `activities` (list) maps to `activity_type` (first)
    // + metadata.activities. Legacy single `activity_type` still supported.
    final List<String>? activitiesPayload;
    if (activityTypes != null && activityTypes.isNotEmpty) {
      activitiesPayload = activityTypes;
    } else if (activityType != null && activityType.isNotEmpty) {
      activitiesPayload = [activityType];
    } else {
      activitiesPayload = null;
    }

    final response = await _dio.post('/blitzes/', data: {
      'group': groupUrl,
      'leader': leaderUrl,
      'expires_at': expiresAt.toIso8601String(),
      'status': 'active',
      if (activitiesPayload != null) 'activities': activitiesPayload,
      'min_opponent_size': minOpponentSize,
      if (maxOpponentSize != null) 'max_opponent_size': maxOpponentSize,
      'swipe_mode': swipeMode,
      if (location != null) 'location': location,
    });
    return BlitzModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Update a blitz session (e.g., to cancel or expire).
  Future<BlitzModel> updateBlitz(String url, {String? status, String? activityType}) async {
    final data = <String, dynamic>{};
    if (status != null) data['status'] = status;
    if (activityType != null) data['activity_type'] = activityType;

    final response = await _dio.patch(url, data: data);
    return BlitzModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get active blitzes that can be discovered (excluding own group).
  Future<List<BlitzModel>> getDiscoverableBlitzes({String? excludeGroupUrl}) async {
    final params = <String, dynamic>{'status': 'active'};

    final response = await _dio.get('/blitzes/', queryParameters: params);
    final list = _extractList(response.data);

    var blitzes = list.map((e) => BlitzModel.fromJson(e as Map<String, dynamic>)).toList();

    // Filter out the user's own group blitz
    if (excludeGroupUrl != null) {
      blitzes = blitzes.where((b) => b.group != excludeGroupUrl).toList();
    }

    return blitzes;
  }

  /// Get the active blitz for a specific group.
  Future<BlitzModel?> getActiveBlitzForGroup(String groupUrl) async {
    final blitzes = await getBlitzes(status: 'active', groupUrl: groupUrl);
    if (blitzes.isEmpty) return null;
    // Defense-in-depth: drop any blitz whose expires_at is already past,
    // even if backend still lists it as active.
    final now = DateTime.now().toUtc();
    final live = blitzes.where((b) {
      final exp = b.expiresAt;
      if (exp == null) return true;
      return exp.toUtc().isAfter(now);
    }).toList();
    if (live.isEmpty) return null;
    return live.first;
  }

  // ─── Blitz Interactions ──────────────────────────────────────

  /// Get blitz interactions, optionally filtered.
  Future<List<BlitzInteractionModel>> getBlitzInteractions({
    String? fromBlitzUrl,
    String? toBlitzUrl,
  }) async {
    final params = <String, dynamic>{};
    if (fromBlitzUrl != null) params['from_blitz'] = fromBlitzUrl;
    if (toBlitzUrl != null) params['to_blitz'] = toBlitzUrl;

    final response = await _dio.get('/blitzinteractions/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => BlitzInteractionModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Create a blitz interaction (like or skip).
  Future<BlitzInteractionModel> createBlitzInteraction({
    required String fromBlitzUrl,
    required String toBlitzUrl,
    required String interactionType,
    bool requiresConsensus = false,
  }) async {
    final response = await _dio.post('/blitzinteractions/', data: {
      'from_blitz': fromBlitzUrl,
      'to_blitz': toBlitzUrl,
      'interaction_type': interactionType,
      'requires_consensus': requiresConsensus,
    });
    return BlitzInteractionModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get a single interaction by URL.
  Future<BlitzInteractionModel> getBlitzInteraction(String url) async {
    final response = await _dio.get(url);
    return BlitzInteractionModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ─── Blitz Votes ─────────────────────────────────────────────

  /// Get votes for a specific interaction.
  Future<List<BlitzVoteModel>> getBlitzVotes({String? interactionUrl}) async {
    final params = <String, dynamic>{};
    if (interactionUrl != null) params['interaction'] = interactionUrl;

    final response = await _dio.get('/blitzvotes/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => BlitzVoteModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Cast or update a vote.
  Future<BlitzVoteModel> updateBlitzVote(String url, {required String vote}) async {
    final response = await _dio.patch(url, data: {
      'vote': vote,
      'voted_at': DateTime.now().toIso8601String(),
    });
    return BlitzVoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get all members of a group with their user data (for member photos carousel).
  Future<List<({UserModel user, GroupMembershipModel membership})>> getGroupMembersWithUsers(
    String groupUrl,
  ) async {
    final memberships = await getGroupMemberships(groupUrl: groupUrl);
    final result = <({UserModel user, GroupMembershipModel membership})>[];

    for (final m in memberships) {
      // Use inline user_detail from backend (no extra request needed)
      if (m.userDetail != null) {
        result.add((user: m.userDetail!, membership: m));
        continue;
      }
      // Fallback: fetch user individually (old backend without user_detail)
      if (m.user == null) continue;
      try {
        final user = await getUser(m.user!);
        result.add((user: user, membership: m));
      } catch (_) {
        // Skip if user can't be fetched
      }
    }
    return result;
  }

  // ─── Matches ──────────────────────────────────────────────────

  /// Get all matches, optionally filtered by status.
  Future<List<MatchModel>> getMatches({String? status}) async {
    final params = <String, dynamic>{};
    if (status != null) params['status'] = status;

    final response = await _dio.get('/matches/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => MatchModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Get a single match by URL.
  Future<MatchModel> getMatch(String url) async {
    final response = await _dio.get(url);
    return MatchModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Create a new match between two blitz sessions.
  Future<MatchModel> createMatch({
    required String blitz1Url,
    required String blitz2Url,
  }) async {
    final response = await _dio.post('/matches/', data: {
      'blitz_1': blitz1Url,
      'blitz_2': blitz2Url,
      'status': 'active',
      'matched_at': DateTime.now().toIso8601String(),
    });
    return MatchModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Update a match (e.g., to change status).
  Future<MatchModel> updateMatch(String url, {String? status}) async {
    final data = <String, dynamic>{};
    if (status != null) data['status'] = status;

    final response = await _dio.patch(url, data: data);
    return MatchModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Check if there's a mutual like between two blitz sessions.
  /// Returns true if both blitzes have liked each other with approved consensus.
  Future<bool> checkMutualLike({
    required int ourBlitzId,
    required int theirBlitzId,
  }) async {
    try {
      final response = await _dio.get(
        '/blitzinteractions/check_mutual/',
        queryParameters: {
          'our_blitz': ourBlitzId,
          'their_blitz': theirBlitzId,
        },
      );
      return response.data['is_mutual'] as bool? ?? false;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return false;
      rethrow;
    } catch (_) {
      rethrow;
    }
  }

  /// Check mutual like using blitz URLs (extracts IDs from URLs).
  Future<bool> checkMutualLikeByUrl({
    required String ourBlitzUrl,
    required String theirBlitzUrl,
  }) async {
    // Extract IDs from URLs (format: http://host/api/blitzes/123/)
    final ourId = _extractIdFromUrl(ourBlitzUrl);
    final theirId = _extractIdFromUrl(theirBlitzUrl);
    if (ourId == null || theirId == null) return false;
    return checkMutualLike(ourBlitzId: ourId, theirBlitzId: theirId);
  }

  /// Confirm a mutual match, creating Match + Chat server-side.
  /// Returns { match_id, chat_id, created }.
  Future<({int matchId, int chatId, bool created})> confirmMatch({
    required int ourBlitzId,
    required int theirBlitzId,
  }) async {
    final response =
        await _dio.post('/blitzinteractions/confirm-match/', data: {
      'our_blitz': ourBlitzId,
      'their_blitz': theirBlitzId,
    });
    final data = response.data as Map<String, dynamic>;
    final matchId = data['match_id'] as int?;
    final chatId = data['chat_id'] as int?;
    if (matchId == null || chatId == null) {
      throw Exception('Invalid confirmMatch response: missing match_id or chat_id');
    }
    return (
      matchId: matchId,
      chatId: chatId,
      created: data['created'] as bool? ?? false,
    );
  }

  /// Extract numeric ID from a DRF hyperlinked URL.
  int? _extractIdFromUrl(String url) {
    final match = RegExp(r'/(\d+)/?$').firstMatch(url);
    return match != null ? int.tryParse(match.group(1)!) : null;
  }

  /// Get matches involving a specific blitz.
  Future<List<MatchModel>> getMatchesForBlitz(String blitzUrl) async {
    // The backend should filter by blitz_1 or blitz_2
    final allMatches = await getMatches();
    return allMatches.where((m) => m.blitz1 == blitzUrl || m.blitz2 == blitzUrl).toList();
  }

  // ─── Match Activities ─────────────────────────────────────────

  /// Get activities for a specific match.
  Future<List<MatchActivityModel>> getMatchActivities({String? matchUrl}) async {
    final params = <String, dynamic>{};
    if (matchUrl != null) params['match'] = matchUrl;

    final response = await _dio.get('/matchactivities/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => MatchActivityModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Create a match activity (timeline event).
  Future<MatchActivityModel> createMatchActivity({
    required String matchUrl,
    required String activityType,
    String? triggeredByUrl,
    String description = '',
  }) async {
    final response = await _dio.post('/matchactivities/', data: {
      'match': matchUrl,
      'activity_type': activityType,
      if (triggeredByUrl != null) 'triggered_by': triggeredByUrl,
      'description': description,
    });
    return MatchActivityModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ─── Chats ──────────────────────────────────────────────────────

  /// Get all chats for the current user.
  Future<List<ChatModel>> getChats() async {
    final response = await _dio.get('/chats/');
    final list = _extractList(response.data);
    return list.map((e) => ChatModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Get a single chat by URL.
  Future<ChatModel> getChat(String url) async {
    final response = await _dio.get(url);
    return ChatModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get chat for a specific match.
  Future<ChatModel?> getChatForMatch(String matchUrl) async {
    final response = await _dio.get('/chats/', queryParameters: {
      'match': matchUrl,
    });
    final list = _extractList(response.data);
    if (list.isEmpty) return null;
    return ChatModel.fromJson(list[0] as Map<String, dynamic>);
  }

  /// Create a new chat for a match.
  Future<ChatModel> createChat({required String matchUrl}) async {
    final response = await _dio.post('/chats/', data: {
      'match': matchUrl,
      'is_active': true,
    });
    return ChatModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get or create chat for a match.
  Future<ChatModel> getOrCreateChatForMatch(String matchUrl) async {
    final existing = await getChatForMatch(matchUrl);
    if (existing != null) return existing;
    return createChat(matchUrl: matchUrl);
  }

  // ─── Messages ───────────────────────────────────────────────────

  /// Get messages for a chat.
  Future<List<MessageModel>> getMessages({
    required String chatUrl,
    int? limit,
    int? offset,
  }) async {
    // Extract chat ID from hyperlinked URL for django-filter compatibility
    final chatId = Uri.parse(chatUrl).pathSegments.where((s) => s.isNotEmpty).last;
    final params = <String, dynamic>{'chat': chatId};
    if (limit != null) params['limit'] = limit;
    if (offset != null) params['offset'] = offset;

    final response = await _dio.get('/messages/', queryParameters: params);
    final list = _extractList(response.data);
    return list.map((e) => MessageModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Send a new message.
  ///
  /// Sender is injected by the backend from the authenticated user; the
  /// client must not send it. `image_url` / `audio_url` are top-level
  /// model fields; any extra keys (e.g. thumbnail_url, duration_seconds)
  /// go into `metadata`.
  Future<MessageModel> sendMessage({
    required String chatUrl,
    required String senderUrl,
    required String content,
    String messageType = 'text',
    Map<String, dynamic>? metadata,
  }) async {
    final payload = <String, dynamic>{
      'chat': chatUrl,
      'message_type': messageType,
    };

    if (content.isNotEmpty) payload['text'] = content;

    Map<String, dynamic>? extraMetadata;
    if (metadata != null) {
      extraMetadata = Map<String, dynamic>.from(metadata);
      final imageUrl = extraMetadata.remove('image_url');
      final audioUrl = extraMetadata.remove('audio_url');
      if (imageUrl is String && imageUrl.isNotEmpty) {
        payload['image_url'] = imageUrl;
      }
      if (audioUrl is String && audioUrl.isNotEmpty) {
        payload['audio_url'] = audioUrl;
      }
      if (extraMetadata.isNotEmpty) payload['metadata'] = extraMetadata;
    }

    final response = await _dio.post('/messages/', data: payload);
    return MessageModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Mark messages as read.
  Future<void> markMessagesAsRead(String chatUrl) async {
    await _dio.post('/messages/mark_read/', data: {
      'chat': chatUrl,
    });
  }

  /// Get unread message count for all chats.
  Future<int> getUnreadMessageCount() async {
    try {
      final response = await _dio.get('/messages/unread_count/');
      return response.data['count'] as int? ?? 0;
    } catch (_) {
      return 0;
    }
  }

  // ─── Profile Photos (Gallery) ──────────────────────────────────

  /// Get all gallery photos for the current user.
  Future<List<ProfilePhotoModel>> getProfilePhotos() async {
    final response = await _dio.get('/profilephotos/');
    final list = _extractList(response.data);
    return list.map((e) => ProfilePhotoModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Create a new profile photo record (after uploading to Firebase Storage).
  Future<ProfilePhotoModel> createProfilePhoto({
    required String imageUrl,
    String? thumbnailUrl,
    int order = 0,
    String? caption,
  }) async {
    final response = await _dio.post('/profilephotos/', data: {
      'image_url': imageUrl,
      if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) 'thumbnail_url': thumbnailUrl,
      'order': order,
      if (caption != null) 'caption': caption,
    });
    return ProfilePhotoModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Update a profile photo (caption, order).
  Future<ProfilePhotoModel> updateProfilePhoto(
    String url, {
    String? caption,
    int? order,
  }) async {
    final data = <String, dynamic>{};
    if (caption != null) data['caption'] = caption;
    if (order != null) data['order'] = order;

    final response = await _dio.patch(url, data: data);
    return ProfilePhotoModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Delete a profile photo record.
  Future<void> deleteProfilePhoto(String url) async {
    await _dio.delete(url);
  }

  /// Reorder profile photos by providing list of photo IDs.
  Future<List<ProfilePhotoModel>> reorderProfilePhotos(List<int> photoIds) async {
    final response = await _dio.post('/profilephotos/reorder/', data: {
      'photo_ids': photoIds,
    });
    final list = response.data as List<dynamic>;
    return list.map((e) => ProfilePhotoModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Update the user's main profile photo URL.
  Future<UserModel> updateUserProfilePhoto(String userUrl, String photoUrl) async {
    final response = await _dio.patch(userUrl, data: {
      'profile_photo': photoUrl,
    });
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  // =========================================================================
  // HEAT MAP / ZONE STATS
  // =========================================================================

  /// Get all zone statistics for the heat map.
  Future<List<ZoneStatsModel>> getZoneStats() async {
    final response = await _dio.get('/zonestatses/');
    final list = response.data as List<dynamic>;
    return list.map((e) => ZoneStatsModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Get zone stats for a specific zone by ID.
  Future<ZoneStatsModel?> getZoneStatsById(String zoneId) async {
    final response = await _dio.get('/zonestatses/', queryParameters: {
      'zone_id': zoneId,
    });
    final list = response.data as List<dynamic>;
    if (list.isEmpty) return null;
    return ZoneStatsModel.fromJson(list.first as Map<String, dynamic>);
  }

  /// Get zone stats for a specific zone by name.
  Future<ZoneStatsModel?> getZoneStatsByName(String zoneName) async {
    final response = await _dio.get('/zonestatses/', queryParameters: {
      'zone_name': zoneName,
    });
    final list = response.data as List<dynamic>;
    if (list.isEmpty) return null;
    return ZoneStatsModel.fromJson(list.first as Map<String, dynamic>);
  }

  /// Get location logs (for debugging/admin purposes).
  Future<List<LocationLogModel>> getLocationLogs({int? limit}) async {
    final params = <String, dynamic>{};
    if (limit != null) params['limit'] = limit;

    final response = await _dio.get('/locationlogs/', queryParameters: params);
    final list = response.data as List<dynamic>;
    return list.map((e) => LocationLogModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Log a location event (during Blitz session).
  Future<LocationLogModel> createLocationLog({
    required double latitude,
    required double longitude,
    required String eventType,
    int? blitzId,
    int? matchId,
  }) async {
    // Backend stores lat/lng as DecimalField(max_digits=9, decimal_places=6);
    // raw sensor values like -116.9167977 exceed 9 total digits and 400.
    final response = await _dio.post('/locationlogs/', data: {
      'latitude': double.parse(latitude.toStringAsFixed(6)),
      'longitude': double.parse(longitude.toStringAsFixed(6)),
      'event_type': eventType,
      if (blitzId != null) 'blitz': blitzId,
      if (matchId != null) 'match': matchId,
    });
    return LocationLogModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get aggregate heat map stats (total groups, matches, active zones).
  Future<Map<String, int>> getHeatMapSummary() async {
    final zones = await getZoneStats();
    int totalGroups = 0;
    int totalPeople = 0;
    int activeZones = 0;

    for (final zone in zones) {
      totalGroups += zone.groupsLive;
      totalPeople += zone.peopleCount;
      if (zone.isActive) activeZones++;
    }

    return {
      'groups_active': totalGroups,
      'people_count': totalPeople,
      'hot_zones': activeZones,
    };
  }

  /// Get real heat map data aggregated from Blitz start locations.
  /// Returns cells with >= minCount Blitzes in the last [hours].
  Future<HeatMapData> getHeatMapData({
    int hours = 24,
    int minCount = 3,
    double cellSize = 0.005,
  }) async {
    final response = await _dio.get('/locationlogs/heatmap/', queryParameters: {
      'hours': hours,
      'min_count': minCount,
      'cell_size': cellSize,
    });
    return HeatMapData.fromJson(response.data as Map<String, dynamic>);
  }

  // =========================================================================
  // SUBSCRIPTIONS / PAYMENTS
  // =========================================================================

  /// Create a Stripe Checkout session for Premium subscription.
  Future<CheckoutResult> createCheckoutSession({
    String? successUrl,
    String? cancelUrl,
  }) async {
    final data = <String, dynamic>{};
    if (successUrl != null) data['success_url'] = successUrl;
    if (cancelUrl != null) data['cancel_url'] = cancelUrl;

    final response = await _dio.post('/subscriptions/create-checkout/', data: data);
    return CheckoutResult.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get the current subscription status.
  Future<SubscriptionStatusData> getSubscriptionStatus() async {
    final response = await _dio.get('/subscriptions/status/');
    return SubscriptionStatusData.fromJson(response.data as Map<String, dynamic>);
  }

  /// Cancel the current subscription.
  Future<void> cancelSubscription({bool immediate = false}) async {
    await _dio.post('/subscriptions/cancel/', data: {
      'immediate': immediate,
    });
  }

  /// Reactivate a cancelled subscription (before period end).
  Future<void> reactivateSubscription() async {
    await _dio.post('/subscriptions/reactivate/');
  }

  // ─── Match Mute ──────────────────────────────────────────────────

  /// Mute a match (stop notifications).
  Future<void> muteMatch(int matchId) async {
    await _dio.post('/matches/$matchId/mute/');
  }

  /// Unmute a match (resume notifications).
  Future<void> unmuteMatch(int matchId) async {
    await _dio.post('/matches/$matchId/unmute/');
  }

  // ─── Reports ──────────────────────────────────────────────────────

  /// Submit a report.
  Future<ReportModel> submitReport({
    required ReportType type,
    required int targetId,
    required ReportReason reason,
    String description = '',
  }) async {
    final response = await _dio.post('/reports/', data: {
      'report_type': type.name,
      'target_id': targetId,
      'reason': reason.name,
      if (description.isNotEmpty) 'description': description,
    });
    return ReportModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ─── Discoverable Blitzes (Recommendation) ────────────────────────

  /// Get discoverable blitzes with recommendation scoring from backend.
  Future<List<BlitzModel>> getRecommendedBlitzes() async {
    final response = await _dio.get('/blitzes/discoverable/');
    final list = _extractList(response.data);
    return list.map((e) => BlitzModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ─── Memories ──────────────────────────────────────────────────────

  /// Create a new memory for a match.
  Future<Map<String, dynamic>> createMemory({
    required String matchUrl,
    required String memoryType,
    required String title,
    required String eventDate,
    String notes = '',
    String locationName = '',
    List<String> photoUrls = const [],
  }) async {
    final response = await _dio.post('/memories/', data: {
      'match': matchUrl,
      'memory_type': memoryType,
      'title': title,
      'event_date': eventDate,
      if (notes.isNotEmpty) 'notes': notes,
      if (locationName.isNotEmpty) 'location_name': locationName,
    });
    final memoryData = response.data as Map<String, dynamic>;

    // Create memory photos if URLs provided
    final memoryUrl = memoryData['url'] as String?;
    if (memoryUrl != null) {
      for (int i = 0; i < photoUrls.length; i++) {
        await _dio.post('/memoryphotos/', data: {
          'memory': memoryUrl,
          'image_url': photoUrls[i],
          'order': i,
        });
      }
    }

    return memoryData;
  }

  /// Get all memories for a specific match.
  Future<List<Map<String, dynamic>>> getMemoriesForMatch(int matchId) async {
    final response = await _dio.get('/memories/', queryParameters: {
      'match': matchId,
    });
    final list = _extractList(response.data);
    return list.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Get photos for a specific memory.
  Future<List<Map<String, dynamic>>> getMemoryPhotos(String memoryUrl) async {
    final response = await _dio.get('/memoryphotos/', queryParameters: {
      'memory': memoryUrl,
    });
    final list = _extractList(response.data);
    return list.map((e) => e as Map<String, dynamic>).toList();
  }

  // ─── Meetup Plans ──────────────────────────────────────────────────

  /// Get meetup plans for a specific match.
  /// Backend's django-filter expects PK on the FK field, so extract numeric ID.
  Future<List<MeetupPlanModel>> getMeetupPlansForMatch(String matchUrl) async {
    final segments = Uri.parse(matchUrl)
        .pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    final matchId = segments.isNotEmpty ? int.tryParse(segments.last) : null;
    if (matchId == null) return [];
    final response = await _dio.get('/meetupplans/', queryParameters: {
      'match': matchId,
    });
    final list = _extractList(response.data);
    return list.map((e) => MeetupPlanModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Create a new meetup plan.
  Future<MeetupPlanModel> createMeetupPlan({
    required String matchUrl,
    required String proposedByUrl,
    required String title,
    DateTime? scheduledAt,
    String locationName = '',
    String locationAddress = '',
    String notes = '',
  }) async {
    final response = await _dio.post('/meetupplans/', data: {
      'match': matchUrl,
      'proposed_by': proposedByUrl,
      'title': title,
      if (scheduledAt != null) 'scheduled_at': scheduledAt.toIso8601String(),
      if (locationName.isNotEmpty) 'location_name': locationName,
      if (locationAddress.isNotEmpty) 'location_address': locationAddress,
      if (notes.isNotEmpty) 'notes': notes,
      'status': 'proposed',
    });
    return MeetupPlanModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Update the status of a meetup plan.
  Future<MeetupPlanModel> updateMeetupPlanStatus(String planUrl, String status) async {
    final response = await _dio.patch(planUrl, data: {'status': status});
    return MeetupPlanModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ─── Chat Presence ────────────────────────────────────────────────

  /// Get online member count for a chat.
  Future<OnlineCountData> getOnlineCount(int chatId) async {
    final response = await _dio.get('/chats/$chatId/online-count/');
    return OnlineCountData.fromJson(response.data as Map<String, dynamic>);
  }

  // ─── User Stats ─────────────────────────────────────────────────

  /// Get detailed user stats (Premium feature).
  Future<Map<String, dynamic>> getDetailedStats() async {
    final response = await _dio.get('/users/detailed_stats/');
    return response.data as Map<String, dynamic>;
  }

  // ─── Solo Mode ────────────────────────────────────────────────────

  /// Get discoverable users for Solo Mode swiping.
  Future<List<DiscoverableUserModel>> getDiscoverableUsers() async {
    final response = await _dio.get('/users/discoverable/');
    final list = _extractList(response.data);
    return list
        .map((e) =>
            DiscoverableUserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Swipe right on a user in Solo Mode (canonical endpoint).
  /// Creates a SoloMatch record. Returns match status and ID.
  Future<({bool isMatch, int? soloMatchId, int? chatId})> soloSwipe(
      int targetUserId) async {
    final response = await _dio.post('/solomatches/swipe/', data: {
      'target_user_id': targetUserId,
    });
    final data = response.data as Map<String, dynamic>;
    return (
      isMatch: data['is_match'] as bool? ?? false,
      soloMatchId: data['solo_match_id'] as int?,
      chatId: data['chat_id'] as int?,
    );
  }

  /// Get solo matches with optional status and direction filters.
  Future<List<SoloMatchModel>> getSoloMatches({
    String? status,
    String? direction,
  }) async {
    final params = <String, dynamic>{};
    if (status != null) params['status'] = status;
    if (direction != null) params['direction'] = direction;
    final response = await _dio.get('/solomatches/', queryParameters: params);
    final list = _extractList(response.data);
    return list
        .map((e) => SoloMatchModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Get a single solo match by ID.
  Future<SoloMatchModel> getSoloMatch(int id) async {
    final response = await _dio.get('/solomatches/$id/');
    return SoloMatchModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Cancel a solo match.
  Future<void> cancelSoloMatch(int id) async {
    await _dio.post('/solomatches/$id/cancel/');
  }

  /// Propose a shared Blitz from a Solo Mode chat.
  /// Returns 'proposed' (waiting for partner) or 'started' (Blitz created).
  Future<Map<String, dynamic>> proposeSoloBlitz(
    int soloMatchId, {
    required String activityType,
    int durationMinutes = 60,
  }) async {
    final response = await _dio.post(
      '/solomatches/$soloMatchId/propose_blitz/',
      data: {
        'activity_type': activityType,
        'duration_minutes': durationMinutes,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Get the current Blitz proposal state for a Solo Mode chat.
  Future<Map<String, dynamic>> getSoloBlitzProposal(int soloMatchId) async {
    final response =
        await _dio.get('/solomatches/$soloMatchId/blitz_proposal/');
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Get coordination state for a solo match.
  Future<SoloCoordinationModel> getCoordination(int id) async {
    final response = await _dio.get('/solocoordinations/$id/');
    return SoloCoordinationModel.fromJson(
        response.data as Map<String, dynamic>);
  }

  /// Update coordination preferences (categories, time, zone).
  /// Canonical payload: { categories: [...], time: { date, start_time, end_time }, zone: { name } }
  Future<SoloCoordinationModel> updateCoordinationPreferences(
    int id, {
    required List<String> categories,
    Map<String, String>? time,
    Map<String, String>? zone,
  }) async {
    final response =
        await _dio.post('/solocoordinations/$id/update_preferences/', data: {
      'categories': categories,
      if (time != null) 'time': time,
      if (zone != null) 'zone': zone,
    });
    return SoloCoordinationModel.fromJson(
        response.data as Map<String, dynamic>);
  }

  /// Mark the current user as ready in the coordination.
  Future<SoloCoordinationModel> markCoordinationReady(int id) async {
    final response = await _dio.post('/solocoordinations/$id/ready/');
    return SoloCoordinationModel.fromJson(
        response.data as Map<String, dynamic>);
  }

  /// Start a Blitz from a completed coordination.
  Future<Map<String, dynamic>> startCoordinationBlitz(int id) async {
    final response = await _dio.post('/solocoordinations/$id/start/');
    return response.data as Map<String, dynamic>;
  }

  /// Create a quick duo group + blitz for Solo Mode.
  Future<({GroupModel group, BlitzModel blitz})> createQuickDuo({
    required int otherUserId,
    required String activityType,
    int durationMinutes = 60,
  }) async {
    final response = await _dio.post('/groups/quick_duo/', data: {
      'other_user_id': otherUserId,
      'activity_type': activityType,
      'duration_minutes': durationMinutes,
    });
    final data = response.data as Map<String, dynamic>;
    return (
      group: GroupModel.fromJson(data['group'] as Map<String, dynamic>),
      blitz: BlitzModel.fromJson(data['blitz'] as Map<String, dynamic>),
    );
  }
}

/// Heat map cell representing a geographic area with Blitz activity.
class HeatMapCell {
  final double lat;
  final double lng;
  final int count;
  final double intensity;
  final int radiusM;
  final String? trendingActivity;
  final Map<String, int> activities;

  const HeatMapCell({
    required this.lat,
    required this.lng,
    required this.count,
    required this.intensity,
    required this.radiusM,
    this.trendingActivity,
    this.activities = const {},
  });

  factory HeatMapCell.fromJson(Map<String, dynamic> json) {
    final activitiesRaw = json['activities'] as Map<String, dynamic>? ?? {};
    return HeatMapCell(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      count: json['count'] as int,
      intensity: (json['intensity'] as num).toDouble(),
      radiusM: json['radius_m'] as int,
      trendingActivity: json['trending_activity'] as String?,
      activities: activitiesRaw.map((k, v) => MapEntry(k, v as int)),
    );
  }
}

/// Trending activity with count.
class TrendingActivity {
  final String activity;
  final int count;

  const TrendingActivity({required this.activity, required this.count});

  factory TrendingActivity.fromJson(Map<String, dynamic> json) {
    return TrendingActivity(
      activity: json['activity'] as String,
      count: json['count'] as int,
    );
  }
}

/// Heat map data containing all active cells and summary stats.
class HeatMapData {
  final List<HeatMapCell> cells;
  final int totalBlitzes;
  final int hotZones;
  final int hoursBack;
  final int minCount;
  final List<TrendingActivity> trendingActivities;

  const HeatMapData({
    required this.cells,
    required this.totalBlitzes,
    required this.hotZones,
    required this.hoursBack,
    required this.minCount,
    this.trendingActivities = const [],
  });

  factory HeatMapData.fromJson(Map<String, dynamic> json) {
    final cellsList = (json['cells'] as List<dynamic>?) ?? [];
    final trendingList = (json['trending_activities'] as List<dynamic>?) ?? [];
    return HeatMapData(
      cells: cellsList
          .map((e) => HeatMapCell.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalBlitzes: json['total_blitzes'] as int? ?? 0,
      hotZones: json['hot_zones'] as int? ?? 0,
      hoursBack: json['hours_back'] as int? ?? 24,
      minCount: json['min_count'] as int? ?? 3,
      trendingActivities: trendingList
          .map((e) => TrendingActivity.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get isEmpty => cells.isEmpty;
  bool get isNotEmpty => cells.isNotEmpty;
}

/// Group invite code information.
class GroupInviteInfo {
  final String inviteCode;
  final int groupId;
  final String? groupName;
  final String? message;

  const GroupInviteInfo({
    required this.inviteCode,
    required this.groupId,
    this.groupName,
    this.message,
  });

  factory GroupInviteInfo.fromJson(Map<String, dynamic> json) {
    return GroupInviteInfo(
      inviteCode: json['invite_code'] as String,
      groupId: json['group_id'] as int,
      groupName: json['group_name'] as String?,
      message: json['message'] as String?,
    );
  }

  /// Generate a shareable link (app deep link).
  String get shareLink => 'https://squadup.app/join/$inviteCode';

  /// Generate share text.
  String get shareText => 'Join my group "${groupName ?? "my group"}" on SquadUp! Use code: $inviteCode or tap: $shareLink';
}

/// Group preview from invite code.
class GroupPreview {
  final int groupId;
  final String groupName;
  final int memberCount;
  final String description;
  final bool isMember;

  const GroupPreview({
    required this.groupId,
    required this.groupName,
    required this.memberCount,
    required this.description,
    required this.isMember,
  });

  factory GroupPreview.fromJson(Map<String, dynamic> json) {
    return GroupPreview(
      groupId: json['group_id'] as int,
      groupName: json['group_name'] as String,
      memberCount: json['member_count'] as int,
      description: json['description'] as String? ?? '',
      isMember: json['is_member'] as bool? ?? false,
    );
  }
}

/// Result of joining a group by invite code.
class JoinGroupResult {
  final String message;
  final int? membershipId;
  final bool alreadyMember;
  final GroupModel? group;

  const JoinGroupResult({
    required this.message,
    this.membershipId,
    this.alreadyMember = false,
    this.group,
  });

  factory JoinGroupResult.fromJson(Map<String, dynamic> json) {
    return JoinGroupResult(
      message: json['message'] as String,
      membershipId: json['membership_id'] as int?,
      alreadyMember: json['already_member'] as bool? ?? false,
      group: json['group'] != null
          ? GroupModel.fromJson(json['group'] as Map<String, dynamic>)
          : null,
    );
  }
}

/// Result of creating a Stripe Checkout session.
class CheckoutResult {
  final String checkoutUrl;
  final String sessionId;

  const CheckoutResult({
    required this.checkoutUrl,
    required this.sessionId,
  });

  factory CheckoutResult.fromJson(Map<String, dynamic> json) {
    return CheckoutResult(
      checkoutUrl: json['checkout_url'] as String,
      sessionId: json['session_id'] as String,
    );
  }
}

/// User subscription status information.
class SubscriptionStatusData {
  final bool hasSubscription;
  final bool isPremium;
  final bool isTrialing;
  final String plan;
  final String status;
  final DateTime? trialEnd;
  final DateTime? currentPeriodEnd;
  final bool cancelAtPeriodEnd;

  const SubscriptionStatusData({
    required this.hasSubscription,
    required this.isPremium,
    required this.isTrialing,
    required this.plan,
    required this.status,
    this.trialEnd,
    this.currentPeriodEnd,
    required this.cancelAtPeriodEnd,
  });

  factory SubscriptionStatusData.fromJson(Map<String, dynamic> json) {
    return SubscriptionStatusData(
      hasSubscription: json['has_subscription'] as bool? ?? false,
      isPremium: json['is_premium'] as bool? ?? false,
      isTrialing: json['is_trialing'] as bool? ?? false,
      plan: json['plan'] as String? ?? 'Free',
      status: json['status'] as String? ?? 'none',
      trialEnd: json['trial_end'] != null
          ? DateTime.parse(json['trial_end'] as String)
          : null,
      currentPeriodEnd: json['current_period_end'] != null
          ? DateTime.parse(json['current_period_end'] as String)
          : null,
      cancelAtPeriodEnd: json['cancel_at_period_end'] as bool? ?? false,
    );
  }

  /// Days remaining in trial period.
  int? get trialDaysRemaining {
    if (trialEnd == null) return null;
    final now = DateTime.now();
    if (trialEnd!.isBefore(now)) return 0;
    return trialEnd!.difference(now).inDays;
  }

  /// Whether the subscription is about to end.
  bool get isEnding => cancelAtPeriodEnd && currentPeriodEnd != null;
}

/// Online count data for a chat.
class OnlineCountData {
  final int onlineCount;
  final int totalParticipants;
  final List<String> onlineUsers;

  const OnlineCountData({
    required this.onlineCount,
    required this.totalParticipants,
    this.onlineUsers = const [],
  });

  factory OnlineCountData.fromJson(Map<String, dynamic> json) {
    return OnlineCountData(
      onlineCount: json['online_count'] as int? ?? 0,
      totalParticipants: json['total_participants'] as int? ?? 0,
      onlineUsers: (json['online_users'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
