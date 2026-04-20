import 'package:isar/isar.dart';

import '../../../shared/models/friendship_model.dart';
import '../collections/cached_friendship.dart';

class FriendshipCacheRepository {
  FriendshipCacheRepository(this._isar);
  final Isar _isar;

  Future<List<FriendshipModel>> getAll() async {
    final cached = await _isar.cachedFriendships.where().findAll();
    return cached.map((c) => c.toModel()).toList();
  }

  Future<void> putAll(List<FriendshipModel> friendships) async {
    await _isar.writeTxn(() async {
      await _isar.cachedFriendships.putAll(
        friendships.map((f) => CachedFriendship.fromModel(f)).toList(),
      );
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedFriendships.clear());
  }
}
