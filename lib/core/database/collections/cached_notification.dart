import 'dart:convert';

import 'package:isar/isar.dart';

import '../../../shared/models/notification_model.dart';

part 'cached_notification.g.dart';

@collection
class CachedNotification {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  String? url;
  String? userUrl;

  @enumerated
  CachedNotificationType notificationType = CachedNotificationType.system;

  String title = '';
  String body = '';
  String? dataJson;
  bool isRead = false;
  DateTime? readAt;
  DateTime? serverCreatedAt;
  DateTime lastSyncedAt = DateTime.now();

  NotificationModel toModel() {
    return NotificationModel(
      id: serverId,
      url: url,
      user: userUrl,
      notificationType: _toNotificationType(notificationType),
      title: title,
      body: body,
      data: dataJson != null
          ? jsonDecode(dataJson!) as Map<String, dynamic>
          : null,
      isRead: isRead,
      readAt: readAt,
      createdAt: serverCreatedAt,
    );
  }

  static CachedNotification fromModel(NotificationModel model) {
    return CachedNotification()
      ..serverId = model.id
      ..url = model.url
      ..userUrl = model.user
      ..notificationType = _fromNotificationType(model.notificationType)
      ..title = model.title
      ..body = model.body
      ..dataJson = model.data != null ? jsonEncode(model.data) : null
      ..isRead = model.isRead
      ..readAt = model.readAt
      ..serverCreatedAt = model.createdAt
      ..lastSyncedAt = DateTime.now();
  }

  static NotificationType _toNotificationType(CachedNotificationType type) {
    switch (type) {
      case CachedNotificationType.blitzMatch:
        return NotificationType.blitzMatch;
      case CachedNotificationType.blitzLike:
        return NotificationType.blitzLike;
      case CachedNotificationType.blitzVoteRequest:
        return NotificationType.blitzVoteRequest;
      case CachedNotificationType.newMessage:
        return NotificationType.newMessage;
      case CachedNotificationType.friendRequest:
        return NotificationType.friendRequest;
      case CachedNotificationType.groupInvite:
        return NotificationType.groupInvite;
      case CachedNotificationType.meetupProposed:
        return NotificationType.meetupProposed;
      case CachedNotificationType.meetupConfirmed:
        return NotificationType.meetupConfirmed;
      case CachedNotificationType.blitzExpiring:
        return NotificationType.blitzExpiring;
      case CachedNotificationType.soloConnection:
        return NotificationType.soloConnection;
      case CachedNotificationType.soloMatch:
        return NotificationType.soloMatch;
      case CachedNotificationType.system:
        return NotificationType.system;
    }
  }

  static CachedNotificationType _fromNotificationType(NotificationType type) {
    switch (type) {
      case NotificationType.blitzMatch:
        return CachedNotificationType.blitzMatch;
      case NotificationType.blitzLike:
        return CachedNotificationType.blitzLike;
      case NotificationType.blitzVoteRequest:
        return CachedNotificationType.blitzVoteRequest;
      case NotificationType.newMessage:
        return CachedNotificationType.newMessage;
      case NotificationType.friendRequest:
        return CachedNotificationType.friendRequest;
      case NotificationType.groupInvite:
        return CachedNotificationType.groupInvite;
      case NotificationType.meetupProposed:
        return CachedNotificationType.meetupProposed;
      case NotificationType.meetupConfirmed:
        return CachedNotificationType.meetupConfirmed;
      case NotificationType.blitzExpiring:
        return CachedNotificationType.blitzExpiring;
      case NotificationType.soloConnection:
        return CachedNotificationType.soloConnection;
      case NotificationType.soloMatch:
        return CachedNotificationType.soloMatch;
      case NotificationType.system:
        return CachedNotificationType.system;
    }
  }
}

enum CachedNotificationType {
  blitzMatch,
  blitzLike,
  blitzVoteRequest,
  newMessage,
  friendRequest,
  groupInvite,
  meetupProposed,
  meetupConfirmed,
  blitzExpiring,
  soloConnection,
  soloMatch,
  system,
}
