import 'package:isar/isar.dart';

import '../../../shared/models/user_model.dart';
import '../collections/cached_user.dart';

class UserCacheRepository {
  UserCacheRepository(this._isar);
  final Isar _isar;

  Future<UserModel?> getCurrentUser(String firebaseUid) async {
    final cached = await _isar.cachedUsers
        .where()
        .firebaseUidEqualTo(firebaseUid)
        .findFirst();
    return cached?.toModel();
  }

  Future<UserModel?> getByServerId(int id) async {
    final cached = await _isar.cachedUsers
        .where()
        .serverIdEqualTo(id)
        .findFirst();
    return cached?.toModel();
  }

  Future<void> put(UserModel user) async {
    await _isar.writeTxn(() async {
      await _isar.cachedUsers.put(CachedUser.fromModel(user));
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedUsers.clear());
  }
}
