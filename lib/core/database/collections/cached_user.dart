import 'dart:convert';

import 'package:isar/isar.dart';

import '../../../shared/models/user_model.dart';

part 'cached_user.g.dart';

@collection
class CachedUser {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  int? serverId;

  @Index(unique: true, replace: true)
  String? firebaseUid;

  String? url;
  String firstName = '';
  String lastName = '';
  String email = '';
  String? phone;
  String? profilePhoto;
  bool isVerified = false;
  bool isActive = true;
  String? preferencesJson;
  int memoryCount = 0;
  DateTime? serverCreatedAt;
  DateTime? serverUpdatedAt;
  DateTime lastSyncedAt = DateTime.now();

  UserModel toModel() {
    return UserModel(
      id: serverId,
      url: url,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      firebaseUid: firebaseUid,
      profilePhoto: profilePhoto,
      isVerified: isVerified,
      isActive: isActive,
      preferences: preferencesJson != null
          ? jsonDecode(preferencesJson!) as Map<String, dynamic>
          : null,
      memoryCount: memoryCount,
      createdAt: serverCreatedAt,
      updatedAt: serverUpdatedAt,
    );
  }

  static CachedUser fromModel(UserModel model) {
    return CachedUser()
      ..serverId = model.id
      ..url = model.url
      ..firstName = model.firstName
      ..lastName = model.lastName
      ..email = model.email
      ..phone = model.phone
      ..firebaseUid = model.firebaseUid
      ..profilePhoto = model.profilePhoto
      ..isVerified = model.isVerified
      ..isActive = model.isActive
      ..preferencesJson =
          model.preferences != null ? jsonEncode(model.preferences) : null
      ..memoryCount = model.memoryCount
      ..serverCreatedAt = model.createdAt
      ..serverUpdatedAt = model.updatedAt
      ..lastSyncedAt = DateTime.now();
  }
}
