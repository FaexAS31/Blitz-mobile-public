/// Model for user profile gallery photos.
///
/// Represents additional display photos shown in the user's profile gallery.
/// Main profile photo is stored in [UserModel.profilePhoto].
class ProfilePhotoModel {
  final int? id;
  final String? url;
  final String? user;
  final String imageUrl;
  final String? thumbnailUrl;
  final int order;
  final String? caption;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProfilePhotoModel({
    this.id,
    this.url,
    this.user,
    required this.imageUrl,
    this.thumbnailUrl,
    this.order = 0,
    this.caption,
    this.createdAt,
    this.updatedAt,
  });

  factory ProfilePhotoModel.fromJson(Map<String, dynamic> json) {
    return ProfilePhotoModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      user: json['user'] as String?,
      imageUrl: json['image_url'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String?,
      order: json['order'] as int? ?? 0,
      caption: json['caption'] as String?,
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
      'image_url': imageUrl,
      if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty)
        'thumbnail_url': thumbnailUrl,
      'order': order,
      if (caption != null) 'caption': caption,
    };
  }

  ProfilePhotoModel copyWith({
    int? id,
    String? url,
    String? user,
    String? imageUrl,
    String? thumbnailUrl,
    int? order,
    String? caption,
  }) {
    return ProfilePhotoModel(
      id: id ?? this.id,
      url: url ?? this.url,
      user: user ?? this.user,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      order: order ?? this.order,
      caption: caption ?? this.caption,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  String toString() => 'ProfilePhotoModel(id: $id, order: $order, imageUrl: $imageUrl)';
}
