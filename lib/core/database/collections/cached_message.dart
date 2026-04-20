import 'dart:convert';

import 'package:isar/isar.dart';

import '../../../shared/models/message_model.dart';

part 'cached_message.g.dart';

@collection
class CachedMessage {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  String? url;

  @Index()
  String? chatUrl;

  String? senderUrl;
  int? senderId;
  String? senderName;
  String? senderInitials;
  String? senderAvatar;

  @enumerated
  CachedMessageType messageType = CachedMessageType.text;

  String content = '';
  String? imageUrl;
  String? thumbnailUrl;
  String? metadataJson;
  bool isRead = false;
  DateTime? readAt;
  List<int> readByUserIds = [];
  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;
  DateTime lastSyncedAt = DateTime.now();

  MessageModel toModel() {
    return MessageModel(
      id: serverId,
      url: url,
      chat: chatUrl,
      sender: senderUrl,
      senderId: senderId,
      senderName: senderName,
      senderInitials: senderInitials,
      senderAvatar: senderAvatar,
      messageType: _toMessageType(messageType),
      content: content,
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
      metadata: metadataJson != null
          ? jsonDecode(metadataJson!) as Map<String, dynamic>
          : null,
      isRead: isRead,
      readAt: readAt,
      readByUserIds: readByUserIds,
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
    );
  }

  static CachedMessage fromModel(MessageModel model) {
    return CachedMessage()
      ..serverId = model.id
      ..url = model.url
      ..chatUrl = model.chat
      ..senderUrl = model.sender
      ..senderId = model.senderId
      ..senderName = model.senderName
      ..senderInitials = model.senderInitials
      ..senderAvatar = model.senderAvatar
      ..messageType = _fromMessageType(model.messageType)
      ..content = model.content
      ..imageUrl = model.imageUrl
      ..thumbnailUrl = model.thumbnailUrl
      ..metadataJson =
          model.metadata != null ? jsonEncode(model.metadata) : null
      ..isRead = model.isRead
      ..readAt = model.readAt
      ..readByUserIds = model.readByUserIds
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..lastSyncedAt = DateTime.now();
  }

  static MessageType _toMessageType(CachedMessageType type) {
    switch (type) {
      case CachedMessageType.text:
        return MessageType.text;
      case CachedMessageType.image:
        return MessageType.image;
      case CachedMessageType.audio:
        return MessageType.audio;
      case CachedMessageType.system:
        return MessageType.system;
      case CachedMessageType.location:
        return MessageType.location;
    }
  }

  static CachedMessageType _fromMessageType(MessageType type) {
    switch (type) {
      case MessageType.text:
        return CachedMessageType.text;
      case MessageType.image:
        return CachedMessageType.image;
      case MessageType.audio:
        return CachedMessageType.audio;
      case MessageType.system:
        return CachedMessageType.system;
      case MessageType.location:
        return CachedMessageType.location;
    }
  }
}

enum CachedMessageType { text, image, audio, system, location }
