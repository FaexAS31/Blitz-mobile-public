import 'package:isar/isar.dart';

import '../../../shared/models/message_model.dart';
import '../collections/cached_message.dart';

class MessageCacheRepository {
  MessageCacheRepository(this._isar);
  final Isar _isar;

  Future<List<MessageModel>> getForChat(String chatUrl) async {
    final cached = await _isar.cachedMessages
        .where()
        .chatUrlEqualTo(chatUrl)
        .findAll();
    return cached.map((c) => c.toModel()).toList();
  }

  Future<void> put(MessageModel message) async {
    await _isar.writeTxn(() async {
      await _isar.cachedMessages.put(CachedMessage.fromModel(message));
    });
  }

  Future<void> putAll(List<MessageModel> messages) async {
    await _isar.writeTxn(() async {
      await _isar.cachedMessages.putAll(
        messages.map((m) => CachedMessage.fromModel(m)).toList(),
      );
    });
  }

  Future<void> clear() async {
    await _isar.writeTxn(() => _isar.cachedMessages.clear());
  }
}
