class GroupModel {
  final int? id;
  final String? url;
  final String name;
  final String? description;
  final String? creator; // hyperlinked URL
  final Map<String, dynamic>? colors;
  final bool isNew;
  final bool isActive;
  final Map<String, dynamic>? metadata;
  final int memberCount;
  final List<String> combinedInterests;
  final Map<String, dynamic>? leader;
  final int totalMatches;
  final int totalOutings;
  final int totalMemories;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Whether this group was created via Solo Mode (quick_duo).
  bool get isSoloGroup => metadata?['source'] == 'solo';

  const GroupModel({
    this.id,
    this.url,
    required this.name,
    this.description,
    this.creator,
    this.colors,
    this.isNew = true,
    this.isActive = true,
    this.metadata,
    this.memberCount = 0,
    this.combinedInterests = const [],
    this.leader,
    this.totalMatches = 0,
    this.totalOutings = 0,
    this.totalMemories = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      creator: json['creator'] as String?,
      colors: json['colors'] as Map<String, dynamic>?,
      isNew: json['is_new'] as bool? ?? true,
      isActive: json['is_active'] as bool? ?? true,
      metadata: json['metadata'] as Map<String, dynamic>?,
      memberCount: json['member_count'] as int? ?? 0,
      combinedInterests: (json['combined_interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      leader: json['leader'] as Map<String, dynamic>?,
      totalMatches: json['total_matches'] as int? ?? 0,
      totalOutings: json['total_outings'] as int? ?? 0,
      totalMemories: json['total_memories'] as int? ?? 0,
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
      'name': name,
      if (description != null) 'description': description,
      if (creator != null) 'creator': creator,
      if (colors != null) 'colors': colors,
      'is_new': isNew,
      'is_active': isActive,
      if (metadata != null) 'metadata': metadata,
    };
  }

  GroupModel copyWith({
    int? id,
    String? url,
    String? name,
    String? description,
    String? creator,
    Map<String, dynamic>? colors,
    bool? isNew,
    bool? isActive,
    Map<String, dynamic>? metadata,
    int? memberCount,
    List<String>? combinedInterests,
    Map<String, dynamic>? leader,
    int? totalMatches,
    int? totalOutings,
    int? totalMemories,
  }) {
    return GroupModel(
      id: id ?? this.id,
      url: url ?? this.url,
      name: name ?? this.name,
      description: description ?? this.description,
      creator: creator ?? this.creator,
      colors: colors ?? this.colors,
      isNew: isNew ?? this.isNew,
      isActive: isActive ?? this.isActive,
      metadata: metadata ?? this.metadata,
      memberCount: memberCount ?? this.memberCount,
      combinedInterests: combinedInterests ?? this.combinedInterests,
      leader: leader ?? this.leader,
      totalMatches: totalMatches ?? this.totalMatches,
      totalOutings: totalOutings ?? this.totalOutings,
      totalMemories: totalMemories ?? this.totalMemories,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
