import 'dart:convert';

import 'package:isar/isar.dart';

import '../../../shared/models/profile_model.dart';

part 'cached_profile.g.dart';

@collection
class CachedProfile {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  @Index(unique: true, replace: true)
  String? userUrl;

  String? url;
  String? bio;
  List<String> interests = [];
  int? age;
  String? gender;
  String? defaultLocationJson;
  String? extraDataJson;
  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;
  DateTime lastSyncedAt = DateTime.now();

  ProfileModel toModel() {
    return ProfileModel(
      id: serverId,
      url: url,
      user: userUrl,
      bio: bio,
      interests: interests,
      age: age,
      gender: gender,
      defaultLocation: defaultLocationJson != null
          ? jsonDecode(defaultLocationJson!) as Map<String, dynamic>
          : null,
      extraData: extraDataJson != null
          ? jsonDecode(extraDataJson!) as Map<String, dynamic>
          : null,
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
    );
  }

  static CachedProfile fromModel(ProfileModel model) {
    return CachedProfile()
      ..serverId = model.id
      ..url = model.url
      ..userUrl = model.user
      ..bio = model.bio
      ..interests = model.interests
      ..age = model.age
      ..gender = model.gender
      ..defaultLocationJson = model.defaultLocation != null
          ? jsonEncode(model.defaultLocation)
          : null
      ..extraDataJson =
          model.extraData != null ? jsonEncode(model.extraData) : null
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..lastSyncedAt = DateTime.now();
  }
}
