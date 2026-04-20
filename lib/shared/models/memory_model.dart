/// Type of memory.
enum MemoryType { photo, meetup, note }

/// Model for a memory associated with a match.
class MemoryModel {
  final int? id;
  final String? url;
  final String? match;
  final String? createdBy;
  final MemoryType memoryType;
  final String title;
  final DateTime? eventDate;
  final String notes;
  final String locationName;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<MemoryPhotoModel> photos;

  const MemoryModel({
    this.id,
    this.url,
    this.match,
    this.createdBy,
    this.memoryType = MemoryType.note,
    this.title = '',
    this.eventDate,
    this.notes = '',
    this.locationName = '',
    this.metadata,
    this.createdAt,
    this.updatedAt,
    this.photos = const [],
  });

  factory MemoryModel.fromJson(Map<String, dynamic> json) {
    return MemoryModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      match: json['match'] as String?,
      createdBy: json['created_by'] as String?,
      memoryType: _parseType(json['memory_type'] as String?),
      title: json['title'] as String? ?? '',
      eventDate: json['event_date'] != null
          ? DateTime.tryParse(json['event_date'] as String)
          : null,
      notes: json['notes'] as String? ?? '',
      locationName: json['location_name'] as String? ?? '',
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      photos: (json['photos'] as List<dynamic>?)
              ?.map((p) =>
                  MemoryPhotoModel.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  /// Display-friendly date label.
  String get eventDateDisplay {
    if (eventDate == null) return 'No date';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[eventDate!.month - 1]} ${eventDate!.day}, ${eventDate!.year}';
  }

  /// Relative time since creation.
  String get timeAgo {
    if (createdAt == null) return '';
    final diff = DateTime.now().difference(createdAt!);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return '${diff.inMinutes}m ago';
  }

  static MemoryType _parseType(String? value) {
    switch (value) {
      case 'photo':
        return MemoryType.photo;
      case 'meetup':
        return MemoryType.meetup;
      case 'note':
        return MemoryType.note;
      default:
        return MemoryType.note;
    }
  }
}

/// Model for a photo attached to a memory.
class MemoryPhotoModel {
  final int? id;
  final String? url;
  final String? memory;
  final String imageUrl;
  final int order;
  final DateTime? createdAt;

  const MemoryPhotoModel({
    this.id,
    this.url,
    this.memory,
    this.imageUrl = '',
    this.order = 0,
    this.createdAt,
  });

  factory MemoryPhotoModel.fromJson(Map<String, dynamic> json) {
    return MemoryPhotoModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      memory: json['memory'] as String?,
      imageUrl: json['image_url'] as String? ?? '',
      order: json['order'] as int? ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
