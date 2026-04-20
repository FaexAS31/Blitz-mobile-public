import 'package:isar/isar.dart';

import '../../../shared/models/chat_model.dart';

part 'cached_chat.g.dart';

@collection
class CachedChat {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  String? url;
  String? match;
  String? matchName;
  int? matchId;
  int participantCount = 0;
  bool isActive = true;
  bool isSolo = false;
  int? soloMatchId;
  int? groupId;
  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;

  @Index()
  DateTime? lastMessageAt;

  int unreadCount = 0;
  String? lastMessagePreview;
  DateTime lastSyncedAt = DateTime.now();

  ChatModel toModel() {
    return ChatModel(
      id: serverId,
      url: url,
      match: match,
      matchName: matchName,
      matchId: matchId,
      participantCount: participantCount,
      isActive: isActive,
      isSolo: isSolo,
      soloMatchId: soloMatchId,
      groupId: groupId,
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
      lastMessageAt: lastMessageAt,
      unreadCount: unreadCount,
      lastMessagePreview: lastMessagePreview,
    );
  }

  static CachedChat fromModel(ChatModel model) {
    return CachedChat()
      ..serverId = model.id
      ..url = model.url
      ..match = model.match
      ..matchName = model.matchName
      ..matchId = model.matchId
      ..participantCount = model.participantCount
      ..isActive = model.isActive
      ..isSolo = model.isSolo
      ..soloMatchId = model.soloMatchId
      ..groupId = model.groupId
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..lastMessageAt = model.lastMessageAt
      ..unreadCount = model.unreadCount
      ..lastMessagePreview = model.lastMessagePreview
      ..lastSyncedAt = DateTime.now();
  }
}
