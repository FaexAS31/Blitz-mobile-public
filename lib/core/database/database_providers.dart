import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import 'database_service.dart';
import 'repositories/chat_cache_repository.dart';
import 'repositories/friendship_cache_repository.dart';
import 'repositories/group_cache_repository.dart';
import 'repositories/match_cache_repository.dart';
import 'repositories/message_cache_repository.dart';
import 'repositories/notification_cache_repository.dart';
import 'repositories/profile_cache_repository.dart';
import 'repositories/user_cache_repository.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  ref.onDispose(() {
    DatabaseService.instance.close();
  });
  return DatabaseService.instance;
});

final isarProvider = Provider<Isar>((ref) {
  return ref.watch(databaseServiceProvider).isar;
});

final userCacheProvider = Provider<UserCacheRepository>((ref) {
  return UserCacheRepository(ref.watch(isarProvider));
});

final profileCacheProvider = Provider<ProfileCacheRepository>((ref) {
  return ProfileCacheRepository(ref.watch(isarProvider));
});

final groupCacheProvider = Provider<GroupCacheRepository>((ref) {
  return GroupCacheRepository(ref.watch(isarProvider));
});

final chatCacheProvider = Provider<ChatCacheRepository>((ref) {
  return ChatCacheRepository(ref.watch(isarProvider));
});

final messageCacheProvider = Provider<MessageCacheRepository>((ref) {
  return MessageCacheRepository(ref.watch(isarProvider));
});

final matchCacheProvider = Provider<MatchCacheRepository>((ref) {
  return MatchCacheRepository(ref.watch(isarProvider));
});

final friendshipCacheProvider = Provider<FriendshipCacheRepository>((ref) {
  return FriendshipCacheRepository(ref.watch(isarProvider));
});

final notificationCacheProvider = Provider<NotificationCacheRepository>((ref) {
  return NotificationCacheRepository(ref.watch(isarProvider));
});
