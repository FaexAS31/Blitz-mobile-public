import 'package:isar/isar.dart';

import '../../../shared/models/chat_model.dart';
import '../collections/cached_chat.dart';

class ChatCacheRepository {
  ChatCacheRepository(this._isar);
  final Isar _isar;

  Future<List<ChatModel>> getAll() async {
    final cached = await _isar.cachedChats.where().findAll();
    return cached.map((c) => c.toModel()).toList();
  }

  Future<ChatModel?> getByServerId(int id) async {
    final cached = await _isar.cachedChats
        .where()
        .serverIdEqualTo(id)
        .findFirst();
    return cached?.toModel();
  }

  Future<void> putAll(List<ChatModel> chats) async {
    await _isar.writeTxn(() async {
      await _isar.cachedChats.putAll(
        chats.map((c) => CachedChat.fromModel(c)).toList(),
      );
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedChats.clear());
  }
}
