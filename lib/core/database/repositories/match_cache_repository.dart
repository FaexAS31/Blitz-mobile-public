import 'package:isar/isar.dart';

import '../../../shared/models/match_model.dart';
import '../collections/cached_match.dart';

class MatchCacheRepository {
  MatchCacheRepository(this._isar);
  final Isar _isar;

  Future<List<MatchModel>> getAll() async {
    final cached = await _isar.cachedMatchs.where().findAll();
    return cached.map((c) => c.toModel()).toList();
  }

  Future<MatchModel?> getByServerId(int id) async {
    final cached = await _isar.cachedMatchs
        .where()
        .serverIdEqualTo(id)
        .findFirst();
    return cached?.toModel();
  }

  Future<void> putAll(List<MatchModel> matches) async {
    await _isar.writeTxn(() async {
      await _isar.cachedMatchs.putAll(
        matches.map((m) => CachedMatch.fromModel(m)).toList(),
      );
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedMatchs.clear());
  }
}
