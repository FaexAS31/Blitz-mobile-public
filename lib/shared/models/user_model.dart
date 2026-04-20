/// Lightweight user info returned from search endpoint.
/// Used for adding friends - contains only public info.
class UserSearchResult {
  final int id;
  final String url;
  final String firstName;
  final String lastName;
  final String? profilePhoto;
  /// null = no relationship, 'pending' = request sent/received, 'accepted' = already friends
  final String? friendshipStatus;

  const UserSearchResult({
    required this.id,
    required this.url,
    required this.firstName,
    required this.lastName,
    this.profilePhoto,
    this.friendshipStatus,
  });

  String get fullName => '$firstName $lastName'.trim();

  bool get isPending => friendshipStatus == 'pending';
  bool get isAccepted => friendshipStatus == 'accepted';
  bool get canSendRequest => friendshipStatus == null;

  String get initials {
    final first = firstName.isNotEmpty ? firstName[0] : '';
    final last = lastName.isNotEmpty ? lastName[0] : '';
    return '$first$last'.toUpperCase();
  }

  factory UserSearchResult.fromJson(Map<String, dynamic> json) {
    return UserSearchResult(
      id: json['id'] as int,
      url: json['url'] as String,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      profilePhoto: json['profile_photo'] as String?,
      friendshipStatus: json['friendship_status'] as String?,
    );
  }
}

class UserModel {
  final int? id;
  final String? url;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? firebaseUid;
  final String? profilePhoto;
  final bool isVerified;
  final bool isActive;
  final Map<String, dynamic>? preferences;
  final int memoryCount;
  final bool isPremium;
  final Map<String, dynamic> planFeatures;
  final bool cancelAtPeriodEnd;
  final String? subscriptionEndDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    this.id,
    this.url,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.firebaseUid,
    this.profilePhoto,
    this.isVerified = false,
    this.isActive = true,
    this.preferences,
    this.memoryCount = 0,
    this.isPremium = false,
    this.planFeatures = const {},
    this.cancelAtPeriodEnd = false,
    this.subscriptionEndDate,
    this.createdAt,
    this.updatedAt,
  });

  String get fullName {
    final name = '$firstName $lastName'.trim();
    if (name.isNotEmpty) return name;
    return email.isNotEmpty ? email.split('@').first : 'Usuario';
  }

  String get initials {
    final first = firstName.isNotEmpty ? firstName[0] : '';
    final last = lastName.isNotEmpty ? lastName[0] : '';
    return '$first$last'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      firebaseUid: json['firebase_uid'] as String?,
      profilePhoto: json['profile_photo'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      preferences: json['preferences'] as Map<String, dynamic>?,
      memoryCount: json['total_memories'] as int? ?? 0,
      isPremium: json['is_premium'] as bool? ?? false,
      planFeatures: (json['plan_features'] as Map<String, dynamic>?) ?? const {},
      cancelAtPeriodEnd: json['cancel_at_period_end'] as bool? ?? false,
      subscriptionEndDate: json['subscription_end_date'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      if (phone != null) 'phone': phone,
      if (firebaseUid != null) 'firebase_uid': firebaseUid,
      if (profilePhoto != null) 'profile_photo': profilePhoto,
      'is_verified': isVerified,
      'is_active': isActive,
      if (preferences != null) 'preferences': preferences,
    };
  }

  UserModel copyWith({
    int? id,
    String? url,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? firebaseUid,
    String? profilePhoto,
    bool? isVerified,
    bool? isActive,
    Map<String, dynamic>? preferences,
    int? memoryCount,
    bool? isPremium,
    Map<String, dynamic>? planFeatures,
    bool? cancelAtPeriodEnd,
    String? subscriptionEndDate,
  }) {
    return UserModel(
      id: id ?? this.id,
      url: url ?? this.url,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      isVerified: isVerified ?? this.isVerified,
      isActive: isActive ?? this.isActive,
      preferences: preferences ?? this.preferences,
      memoryCount: memoryCount ?? this.memoryCount,
      isPremium: isPremium ?? this.isPremium,
      planFeatures: planFeatures ?? this.planFeatures,
      cancelAtPeriodEnd: cancelAtPeriodEnd ?? this.cancelAtPeriodEnd,
      subscriptionEndDate: subscriptionEndDate ?? this.subscriptionEndDate,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
