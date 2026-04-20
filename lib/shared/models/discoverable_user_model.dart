/// Model for users returned by the Solo Mode discovery endpoint.
class DiscoverableUserModel {
  final int id;
  final String url;
  final String firstName;
  final String lastName;
  final String? profilePhoto;
  final String bio;
  final List<String> interests;
  final int? age;
  final String gender;
  final Map<String, dynamic> location;
  final int recommendationScore;
  final List<String> commonInterests;
  final List<String> profilePhotos;

  const DiscoverableUserModel({
    required this.id,
    required this.url,
    required this.firstName,
    this.lastName = '',
    this.profilePhoto,
    this.bio = '',
    this.interests = const [],
    this.age,
    this.gender = '',
    this.location = const {},
    this.recommendationScore = 0,
    this.commonInterests = const [],
    this.profilePhotos = const [],
  });

  factory DiscoverableUserModel.fromJson(Map<String, dynamic> json) {
    // Backend returns profile fields flat (not nested under 'profile')
    // and gallery as 'gallery_photos' with {url, thumbnail} objects
    final galleryRaw = json['gallery_photos'] as List<dynamic>? ?? [];
    final galleryUrls = galleryRaw
        .map((e) => e is Map ? (e['url'] as String? ?? '') : e.toString())
        .where((url) => url.isNotEmpty)
        .toList();

    return DiscoverableUserModel(
      id: json['id'] as int,
      url: json['url'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      profilePhoto: json['profile_photo'] as String?,
      bio: json['bio'] as String? ?? '',
      interests: (json['interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      age: json['age'] as int?,
      gender: json['gender'] as String? ?? '',
      location: json['default_location'] as Map<String, dynamic>? ?? {},
      recommendationScore: json['recommendation_score'] as int? ?? 0,
      commonInterests: (json['common_interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      profilePhotos: galleryUrls,
    );
  }

  String get displayName {
    if (lastName.isNotEmpty) return '$firstName $lastName';
    return firstName;
  }

  String get displayNameWithAge {
    if (age != null) return '$displayName, $age';
    return displayName;
  }
}
