import 'dart:convert';

import 'package:isar/isar.dart';

import '../../../shared/models/group_model.dart';

part 'cached_group.g.dart';

@collection
class CachedGroup {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  String? url;
  String name = '';
  String? description;
  String? creator;
  String? colorsJson;
  bool isNew = true;
  bool isActive = true;
  String? metadataJson;
  int memberCount = 0;
  List<String> combinedInterests = [];
  String? leaderJson;
  int totalMatches = 0;
  int totalOutings = 0;
  int totalMemories = 0;
  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;
  DateTime lastSyncedAt = DateTime.now();

  GroupModel toModel() {
    return GroupModel(
      id: serverId,
      url: url,
      name: name,
      description: description,
      creator: creator,
      colors: colorsJson != null
          ? jsonDecode(colorsJson!) as Map<String, dynamic>
          : null,
      isNew: isNew,
      isActive: isActive,
      metadata: metadataJson != null
          ? jsonDecode(metadataJson!) as Map<String, dynamic>
          : null,
      memberCount: memberCount,
      combinedInterests: combinedInterests,
      leader: leaderJson != null
          ? jsonDecode(leaderJson!) as Map<String, dynamic>
          : null,
      totalMatches: totalMatches,
      totalOutings: totalOutings,
      totalMemories: totalMemories,
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
    );
  }

  static CachedGroup fromModel(GroupModel model) {
    return CachedGroup()
      ..serverId = model.id
      ..url = model.url
      ..name = model.name
      ..description = model.description
      ..creator = model.creator
      ..colorsJson = model.colors != null ? jsonEncode(model.colors) : null
      ..isNew = model.isNew
      ..isActive = model.isActive
      ..metadataJson =
          model.metadata != null ? jsonEncode(model.metadata) : null
      ..memberCount = model.memberCount
      ..combinedInterests = model.combinedInterests
      ..leaderJson = model.leader != null ? jsonEncode(model.leader) : null
      ..totalMatches = model.totalMatches
      ..totalOutings = model.totalOutings
      ..totalMemories = model.totalMemories
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..lastSyncedAt = DateTime.now();
  }
}
