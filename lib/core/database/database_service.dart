import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'collections/cached_chat.dart';
import 'collections/cached_friendship.dart';
import 'collections/cached_group.dart';
import 'collections/cached_match.dart';
import 'collections/cached_message.dart';
import 'collections/cached_notification.dart';
import 'collections/cached_profile.dart';
import 'collections/cached_user.dart';

class DatabaseService {
  DatabaseService._();

  static DatabaseService? _instance;
  static DatabaseService get instance {
    assert(_instance != null, 'DatabaseService.initialize() must be called first');
    return _instance!;
  }

  late final Isar _isar;
  Isar get isar => _isar;

  static Future<DatabaseService> initialize() async {
    if (_instance != null) return _instance!;

    final service = DatabaseService._();
    final dir = await getApplicationDocumentsDirectory();

    service._isar = await Isar.open(
      [
        CachedUserSchema,
        CachedProfileSchema,
        CachedGroupSchema,
        CachedChatSchema,
        CachedMessageSchema,
        CachedMatchSchema,
        CachedFriendshipSchema,
        CachedNotificationSchema,
      ],
      directory: dir.path,
      name: 'blitz_cache',
    );

    _instance = service;
    debugPrint('[DatabaseService] Isar initialized at ${dir.path}');
    return service;
  }

  Future<void> clearAll() async {
    await _isar.writeTxn(() async {
      await _isar.cachedUsers.clear();
      await _isar.cachedProfiles.clear();
      await _isar.cachedGroups.clear();
      await _isar.cachedChats.clear();
      await _isar.cachedMessages.clear();
      await _isar.cachedMatchs.clear();
      await _isar.cachedFriendships.clear();
      await _isar.cachedNotifications.clear();
    });
    debugPrint('[DatabaseService] All cached data cleared');
  }

  Future<void> close() async {
    await _isar.close();
    _instance = null;
  }
}
