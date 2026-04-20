import 'package:isar/isar.dart';

import '../../../shared/models/group_model.dart';
import '../collections/cached_group.dart';

class GroupCacheRepository {
  GroupCacheRepository(this._isar);
  final Isar _isar;

  Future<List<GroupModel>> getAll() async {
    final cached = await _isar.cachedGroups.where().findAll();
    return cached.map((c) => c.toModel()).toList();
  }

  Future<GroupModel?> getByServerId(int id) async {
    final cached = await _isar.cachedGroups
        .where()
        .serverIdEqualTo(id)
        .findFirst();
    return cached?.toModel();
  }

  Future<void> putAll(List<GroupModel> groups) async {
    await _isar.writeTxn(() async {
      await _isar.cachedGroups.putAll(
        groups.map((g) => CachedGroup.fromModel(g)).toList(),
      );
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedGroups.clear());
  }
}
