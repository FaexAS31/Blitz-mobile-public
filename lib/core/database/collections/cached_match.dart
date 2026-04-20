import 'dart:convert';

import 'package:isar/isar.dart';

import '../../../shared/models/match_model.dart';

part 'cached_match.g.dart';

@collection
class CachedMatch {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  String? url;
  String? blitz1;
  String? blitz2;

  @enumerated
  CachedMatchStatus status = CachedMatchStatus.active;

  DateTime? matchedAt;
  String? chat;
  String? meetingLocationJson;
  String? metadataJson;
  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;
  bool isMuted = false;
  DateTime lastSyncedAt = DateTime.now();

  MatchModel toModel() {
    return MatchModel(
      id: serverId,
      url: url,
      blitz1: blitz1,
      blitz2: blitz2,
      status: _toMatchStatus(status),
      matchedAt: matchedAt,
      chat: chat,
      meetingLocation: meetingLocationJson != null
          ? jsonDecode(meetingLocationJson!) as Map<String, dynamic>
          : null,
      metadata: metadataJson != null
          ? jsonDecode(metadataJson!) as Map<String, dynamic>
          : null,
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
      isMuted: isMuted,
    );
  }

  static CachedMatch fromModel(MatchModel model) {
    return CachedMatch()
      ..serverId = model.id
      ..url = model.url
      ..blitz1 = model.blitz1
      ..blitz2 = model.blitz2
      ..status = _fromMatchStatus(model.status)
      ..matchedAt = model.matchedAt
      ..chat = model.chat
      ..meetingLocationJson = model.meetingLocation != null
          ? jsonEncode(model.meetingLocation)
          : null
      ..metadataJson =
          model.metadata != null ? jsonEncode(model.metadata) : null
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..isMuted = model.isMuted
      ..lastSyncedAt = DateTime.now();
  }

  static MatchStatus _toMatchStatus(CachedMatchStatus status) {
    switch (status) {
      case CachedMatchStatus.pending:
        return MatchStatus.pending;
      case CachedMatchStatus.active:
        return MatchStatus.active;
      case CachedMatchStatus.chatting:
        return MatchStatus.chatting;
      case CachedMatchStatus.met:
        return MatchStatus.met;
      case CachedMatchStatus.past:
        return MatchStatus.past;
      case CachedMatchStatus.expired:
        return MatchStatus.expired;
      case CachedMatchStatus.cancelled:
        return MatchStatus.cancelled;
    }
  }

  static CachedMatchStatus _fromMatchStatus(MatchStatus status) {
    switch (status) {
      case MatchStatus.pending:
        return CachedMatchStatus.pending;
      case MatchStatus.active:
        return CachedMatchStatus.active;
      case MatchStatus.chatting:
        return CachedMatchStatus.chatting;
      case MatchStatus.met:
        return CachedMatchStatus.met;
      case MatchStatus.past:
        return CachedMatchStatus.past;
      case MatchStatus.expired:
        return CachedMatchStatus.expired;
      case MatchStatus.cancelled:
        return CachedMatchStatus.cancelled;
    }
  }
}

enum CachedMatchStatus { pending, active, chatting, met, past, expired, cancelled }
