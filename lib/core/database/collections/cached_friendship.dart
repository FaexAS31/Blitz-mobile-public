import 'package:isar/isar.dart';

import '../../../shared/models/friendship_model.dart';

part 'cached_friendship.g.dart';

@collection
class CachedFriendship {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  String? url;
  String? userFrom;
  String? userTo;

  @enumerated
  CachedFriendshipStatus status = CachedFriendshipStatus.pending;

  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;
  String? userFromName;
  String? userToName;
  String? userFromEmail;
  String? userToEmail;
  DateTime lastSyncedAt = DateTime.now();

  FriendshipModel toModel() {
    return FriendshipModel(
      id: serverId,
      url: url,
      userFrom: userFrom,
      userTo: userTo,
      status: _toFriendshipStatus(status),
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
      userFromName: userFromName,
      userToName: userToName,
      userFromEmail: userFromEmail,
      userToEmail: userToEmail,
    );
  }

  static CachedFriendship fromModel(FriendshipModel model) {
    return CachedFriendship()
      ..serverId = model.id
      ..url = model.url
      ..userFrom = model.userFrom
      ..userTo = model.userTo
      ..status = _fromFriendshipStatus(model.status)
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..userFromName = model.userFromName
      ..userToName = model.userToName
      ..userFromEmail = model.userFromEmail
      ..userToEmail = model.userToEmail
      ..lastSyncedAt = DateTime.now();
  }

  static FriendshipStatus _toFriendshipStatus(CachedFriendshipStatus status) {
    switch (status) {
      case CachedFriendshipStatus.pending:
        return FriendshipStatus.pending;
      case CachedFriendshipStatus.accepted:
        return FriendshipStatus.accepted;
      case CachedFriendshipStatus.rejected:
        return FriendshipStatus.rejected;
      case CachedFriendshipStatus.blocked:
        return FriendshipStatus.blocked;
    }
  }

  static CachedFriendshipStatus _fromFriendshipStatus(FriendshipStatus status) {
    switch (status) {
      case FriendshipStatus.pending:
        return CachedFriendshipStatus.pending;
      case FriendshipStatus.accepted:
        return CachedFriendshipStatus.accepted;
      case FriendshipStatus.rejected:
        return CachedFriendshipStatus.rejected;
      case FriendshipStatus.blocked:
        return CachedFriendshipStatus.blocked;
    }
  }
}

enum CachedFriendshipStatus { pending, accepted, rejected, blocked }
