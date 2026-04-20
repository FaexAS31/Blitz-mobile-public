enum FriendshipStatus { pending, accepted, rejected, blocked }

enum FriendshipSource { direct, solo }

/// Inline user detail from friendship serializer.
class FriendshipUserDetail {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String? profilePhoto;

  const FriendshipUserDetail({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.profilePhoto,
  });

  factory FriendshipUserDetail.fromJson(Map<String, dynamic> json) {
    return FriendshipUserDetail(
      id: json['id'] as int,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      profilePhoto: json['profile_photo'] as String?,
    );
  }

  String get fullName {
    final parts = [firstName, lastName].where((s) => s.isNotEmpty);
    return parts.isEmpty ? email.split('@').first : parts.join(' ');
  }

  String get initials {
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '${firstName[0]}${lastName[0]}'.toUpperCase();
    }
    if (firstName.isNotEmpty) return firstName[0].toUpperCase();
    return email.isNotEmpty ? email[0].toUpperCase() : '?';
  }
}

class FriendshipModel {
  final int? id;
  final String? url;
  final String? userFrom; // hyperlinked URL
  final String? userTo; // hyperlinked URL
  final FriendshipStatus status;
  final FriendshipSource source;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Inline user details from serializer
  final FriendshipUserDetail? userFromDetail;
  final FriendshipUserDetail? userToDetail;

  // Populated after fetching related user data (legacy)
  final String? userFromName;
  final String? userToName;
  final String? userFromEmail;
  final String? userToEmail;

  const FriendshipModel({
    this.id,
    this.url,
    this.userFrom,
    this.userTo,
    this.status = FriendshipStatus.pending,
    this.source = FriendshipSource.direct,
    this.createdAt,
    this.updatedAt,
    this.userFromDetail,
    this.userToDetail,
    this.userFromName,
    this.userToName,
    this.userFromEmail,
    this.userToEmail,
  });

  factory FriendshipModel.fromJson(Map<String, dynamic> json) {
    return FriendshipModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      userFrom: json['user_from'] as String?,
      userTo: json['user_to'] as String?,
      status: _parseStatus(json['status'] as String?),
      source: _parseSource(json['source'] as String?),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      userFromDetail: json['user_from_detail'] != null
          ? FriendshipUserDetail.fromJson(
              json['user_from_detail'] as Map<String, dynamic>)
          : null,
      userToDetail: json['user_to_detail'] != null
          ? FriendshipUserDetail.fromJson(
              json['user_to_detail'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (userFrom != null) 'user_from': userFrom,
      if (userTo != null) 'user_to': userTo,
      'status': status.name,
      'source': source.name,
    };
  }

  static FriendshipStatus _parseStatus(String? status) {
    switch (status) {
      case 'accepted':
        return FriendshipStatus.accepted;
      case 'rejected':
        return FriendshipStatus.rejected;
      case 'blocked':
        return FriendshipStatus.blocked;
      default:
        return FriendshipStatus.pending;
    }
  }

  static FriendshipSource _parseSource(String? source) {
    switch (source) {
      case 'solo':
        return FriendshipSource.solo;
      default:
        return FriendshipSource.direct;
    }
  }

  FriendshipModel copyWith({
    int? id,
    String? url,
    String? userFrom,
    String? userTo,
    FriendshipStatus? status,
    FriendshipSource? source,
    FriendshipUserDetail? userFromDetail,
    FriendshipUserDetail? userToDetail,
    String? userFromName,
    String? userToName,
    String? userFromEmail,
    String? userToEmail,
  }) {
    return FriendshipModel(
      id: id ?? this.id,
      url: url ?? this.url,
      userFrom: userFrom ?? this.userFrom,
      userTo: userTo ?? this.userTo,
      status: status ?? this.status,
      source: source ?? this.source,
      createdAt: createdAt,
      updatedAt: updatedAt,
      userFromDetail: userFromDetail ?? this.userFromDetail,
      userToDetail: userToDetail ?? this.userToDetail,
      userFromName: userFromName ?? this.userFromName,
      userToName: userToName ?? this.userToName,
      userFromEmail: userFromEmail ?? this.userFromEmail,
      userToEmail: userToEmail ?? this.userToEmail,
    );
  }
}
