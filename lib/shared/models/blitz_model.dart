/// Status of a Blitz session.
enum BlitzStatus { active, expired, cancelled, matched }

/// Swipe mode for a Blitz session.
enum SwipeMode { leader, democratic }

/// Blitz session model - represents a group's time-limited discovery session.
class BlitzModel {
  final int? id;
  final String? url;
  final String? group; // hyperlinked URL to group
  final String? leader; // hyperlinked URL to user
  final SwipeMode swipeMode;
  final BlitzStatus status;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final DateTime? lastActivityAt;
  final Map<String, dynamic>? location;
  final String? activityType; // e.g., "Looking for coffee hangout"
  final int minOpponentSize;
  final int? maxOpponentSize;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Computed from backend or local
  final int? timeRemainingSeconds;
  final String? timeRemainingDisplay;

  // Inline group snapshot from /blitzes/discoverable/ serializer.
  // Present on discoverable responses; null on plain blitz fetches.
  final String? groupName;
  final String? groupDescription;
  final List<String>? groupInterests;
  final int? memberCount;
  final String? groupImage;
  final List<Map<String, dynamic>>? membersPreview;

  const BlitzModel({
    this.id,
    this.url,
    this.group,
    this.leader,
    this.swipeMode = SwipeMode.leader,
    this.status = BlitzStatus.active,
    this.startedAt,
    this.expiresAt,
    this.lastActivityAt,
    this.location,
    this.activityType,
    this.minOpponentSize = 2,
    this.maxOpponentSize,
    this.metadata,
    this.createdAt,
    this.updatedAt,
    this.timeRemainingSeconds,
    this.timeRemainingDisplay,
    this.groupName,
    this.groupDescription,
    this.groupInterests,
    this.memberCount,
    this.groupImage,
    this.membersPreview,
  });

  factory BlitzModel.fromJson(Map<String, dynamic> json) {
    return BlitzModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      group: json['group'] as String?,
      leader: json['leader'] as String?,
      swipeMode: json['swipe_mode'] == 'democratic'
          ? SwipeMode.democratic
          : SwipeMode.leader,
      status: _parseStatus(json['status'] as String?),
      startedAt: json['started_at'] != null
          ? DateTime.tryParse(json['started_at'].toString())
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      lastActivityAt: json['last_activity_at'] != null
          ? DateTime.tryParse(json['last_activity_at'].toString())
          : null,
      location: json['location'] as Map<String, dynamic>?,
      activityType: json['activity_type'] as String?,
      minOpponentSize: json['min_opponent_size'] as int? ?? 2,
      maxOpponentSize: json['max_opponent_size'] as int?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      timeRemainingSeconds: json['time_remaining_seconds'] as int?,
      timeRemainingDisplay: json['time_remaining_display'] as String?,
      groupName: json['group_name'] as String?,
      groupDescription: json['group_description'] as String?,
      groupInterests: (json['group_interests'] as List?)
          ?.map((e) => e.toString())
          .toList(),
      memberCount: json['member_count'] as int?,
      groupImage: json['group_image'] as String?,
      membersPreview: (json['members_preview'] as List?)
          ?.whereType<Map>()
          .map((m) => m.cast<String, dynamic>())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (group != null) 'group': group,
      if (leader != null) 'leader': leader,
      'swipe_mode': swipeMode.name,
      'status': status.name,
      if (expiresAt != null) 'expires_at': expiresAt!.toIso8601String(),
      if (location != null) 'location': location,
      if (activityType != null) 'activity_type': activityType,
      'min_opponent_size': minOpponentSize,
      if (maxOpponentSize != null) 'max_opponent_size': maxOpponentSize,
      if (metadata != null) 'metadata': metadata,
    };
  }

  BlitzModel copyWith({
    int? id,
    String? url,
    String? group,
    String? leader,
    SwipeMode? swipeMode,
    BlitzStatus? status,
    DateTime? startedAt,
    DateTime? expiresAt,
    DateTime? lastActivityAt,
    Map<String, dynamic>? location,
    String? activityType,
    int? minOpponentSize,
    int? maxOpponentSize,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? timeRemainingSeconds,
    String? timeRemainingDisplay,
    String? groupName,
    String? groupDescription,
    List<String>? groupInterests,
    int? memberCount,
    String? groupImage,
    List<Map<String, dynamic>>? membersPreview,
  }) {
    return BlitzModel(
      id: id ?? this.id,
      url: url ?? this.url,
      group: group ?? this.group,
      leader: leader ?? this.leader,
      swipeMode: swipeMode ?? this.swipeMode,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      location: location ?? this.location,
      activityType: activityType ?? this.activityType,
      minOpponentSize: minOpponentSize ?? this.minOpponentSize,
      maxOpponentSize: maxOpponentSize ?? this.maxOpponentSize,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      timeRemainingSeconds: timeRemainingSeconds ?? this.timeRemainingSeconds,
      timeRemainingDisplay: timeRemainingDisplay ?? this.timeRemainingDisplay,
      groupName: groupName ?? this.groupName,
      groupDescription: groupDescription ?? this.groupDescription,
      groupInterests: groupInterests ?? this.groupInterests,
      memberCount: memberCount ?? this.memberCount,
      groupImage: groupImage ?? this.groupImage,
      membersPreview: membersPreview ?? this.membersPreview,
    );
  }

  /// Check if the blitz is still active (not expired).
  bool get isActive {
    if (status != BlitzStatus.active) return false;
    if (expiresAt == null) return true;
    return DateTime.now().isBefore(expiresAt!);
  }

  /// Calculate time remaining in seconds locally.
  int get localTimeRemainingSeconds {
    if (expiresAt == null) return 0;
    final diff = expiresAt!.difference(DateTime.now());
    return diff.inSeconds > 0 ? diff.inSeconds : 0;
  }

  /// Format time remaining matching web canonical: "Xd Xh", "Xh XXm", or "M:SS".
  String get localTimeRemainingDisplay {
    final s = localTimeRemainingSeconds;
    if (s >= 86400) {
      final d = s ~/ 86400;
      final h = (s % 86400) ~/ 3600;
      return '${d}d ${h}h';
    }
    if (s >= 3600) {
      final h = s ~/ 3600;
      final m = (s % 3600) ~/ 60;
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
    final minutes = s ~/ 60;
    final secs = s % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  static BlitzStatus _parseStatus(String? value) {
    switch (value) {
      case 'active':
        return BlitzStatus.active;
      case 'expired':
        return BlitzStatus.expired;
      case 'cancelled':
        return BlitzStatus.cancelled;
      case 'matched':
        return BlitzStatus.matched;
      default:
        return BlitzStatus.active;
    }
  }
}
