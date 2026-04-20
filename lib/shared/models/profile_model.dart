class ProfileModel {
  final int? id;
  final String? url;
  final String? user; // hyperlinked URL to User
  final String? bio;
  final List<String> interests;
  final int? age;
  final String? gender;
  final Map<String, dynamic>? defaultLocation;
  final Map<String, dynamic>? extraData;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProfileModel({
    this.id,
    this.url,
    this.user,
    this.bio,
    this.interests = const [],
    this.age,
    this.gender,
    this.defaultLocation,
    this.extraData,
    this.createdAt,
    this.updatedAt,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      user: json['user'] as String?,
      bio: json['bio'] as String?,
      interests: _parseInterests(json['interests']),
      age: json['age'] as int?,
      gender: json['gender'] as String?,
      defaultLocation: json['default_location'] as Map<String, dynamic>?,
      extraData: json['extra_data'] as Map<String, dynamic>?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (user != null) 'user': user,
      if (bio != null) 'bio': bio,
      'interests': interests,
      if (age != null) 'age': age,
      if (gender != null) 'gender': gender,
      if (defaultLocation != null) 'default_location': defaultLocation,
      if (extraData != null) 'extra_data': extraData,
    };
  }

  static List<String> _parseInterests(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    if (raw is String && raw.isNotEmpty) {
      return raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return [];
  }

  ProfileModel copyWith({
    int? id,
    String? url,
    String? user,
    String? bio,
    List<String>? interests,
    int? age,
    String? gender,
    Map<String, dynamic>? defaultLocation,
    Map<String, dynamic>? extraData,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      url: url ?? this.url,
      user: user ?? this.user,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      defaultLocation: defaultLocation ?? this.defaultLocation,
      extraData: extraData ?? this.extraData,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
