import 'package:isar/isar.dart';

import '../../../shared/models/profile_model.dart';
import '../collections/cached_profile.dart';

class ProfileCacheRepository {
  ProfileCacheRepository(this._isar);
  final Isar _isar;

  Future<ProfileModel?> getByUserUrl(String userUrl) async {
    final cached = await _isar.cachedProfiles
        .where()
        .userUrlEqualTo(userUrl)
        .findFirst();
    return cached?.toModel();
  }

  Future<void> put(ProfileModel profile) async {
    await _isar.writeTxn(() async {
      await _isar.cachedProfiles.put(CachedProfile.fromModel(profile));
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedProfiles.clear());
  }
}
