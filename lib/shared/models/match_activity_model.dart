/// Type of activity in a match timeline.
enum MatchActivityType {
  matchCreated,
  chatStarted,
  planSuggested,
  planAccepted,
  meetupConfirmed,
  meetupCompleted,
  memoryAdded,
  photoShared,
}

/// MatchActivity model - represents an event in the match timeline.
class MatchActivityModel {
  final int? id;
  final String? url;
  final String? match; // hyperlinked URL to Match
  final MatchActivityType activityType;
  final String? triggeredBy; // hyperlinked URL to User who triggered
  final String description;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;

  const MatchActivityModel({
    this.id,
    this.url,
    this.match,
    this.activityType = MatchActivityType.matchCreated,
    this.triggeredBy,
    this.description = '',
    this.metadata,
    this.createdAt,
  });

  factory MatchActivityModel.fromJson(Map<String, dynamic> json) {
    return MatchActivityModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      match: json['match'] as String?,
      activityType: _parseActivityType(json['activity_type'] as String?),
      triggeredBy: json['triggered_by'] as String?,
      description: json['description'] as String? ?? '',
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (match != null) 'match': match,
      'activity_type': _activityTypeToString(activityType),
      if (triggeredBy != null) 'triggered_by': triggeredBy,
      'description': description,
      if (metadata != null) 'metadata': metadata,
    };
  }

  MatchActivityModel copyWith({
    int? id,
    String? url,
    String? match,
    MatchActivityType? activityType,
    String? triggeredBy,
    String? description,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
  }) {
    return MatchActivityModel(
      id: id ?? this.id,
      url: url ?? this.url,
      match: match ?? this.match,
      activityType: activityType ?? this.activityType,
      triggeredBy: triggeredBy ?? this.triggeredBy,
      description: description ?? this.description,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Get icon name for the activity type.
  String get iconName {
    switch (activityType) {
      case MatchActivityType.matchCreated:
        return 'heart';
      case MatchActivityType.chatStarted:
        return 'messageCircle';
      case MatchActivityType.planSuggested:
        return 'calendar';
      case MatchActivityType.planAccepted:
        return 'checkCircle';
      case MatchActivityType.meetupConfirmed:
        return 'mapPin';
      case MatchActivityType.meetupCompleted:
        return 'partyPopper';
      case MatchActivityType.memoryAdded:
        return 'star';
      case MatchActivityType.photoShared:
        return 'camera';
    }
  }

  /// Format created date for timeline display.
  String get timeAgo {
    if (createdAt == null) return '';
    final diff = DateTime.now().difference(createdAt!);
    if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    }
    return 'Just now';
  }

  static MatchActivityType _parseActivityType(String? value) {
    switch (value) {
      case 'match_created':
        return MatchActivityType.matchCreated;
      case 'chat_started':
        return MatchActivityType.chatStarted;
      case 'plan_suggested':
        return MatchActivityType.planSuggested;
      case 'plan_accepted':
        return MatchActivityType.planAccepted;
      case 'meetup_confirmed':
        return MatchActivityType.meetupConfirmed;
      case 'meetup_completed':
        return MatchActivityType.meetupCompleted;
      case 'memory_added':
        return MatchActivityType.memoryAdded;
      case 'photo_shared':
        return MatchActivityType.photoShared;
      default:
        return MatchActivityType.matchCreated;
    }
  }

  static String _activityTypeToString(MatchActivityType type) {
    switch (type) {
      case MatchActivityType.matchCreated:
        return 'match_created';
      case MatchActivityType.chatStarted:
        return 'chat_started';
      case MatchActivityType.planSuggested:
        return 'plan_suggested';
      case MatchActivityType.planAccepted:
        return 'plan_accepted';
      case MatchActivityType.meetupConfirmed:
        return 'meetup_confirmed';
      case MatchActivityType.meetupCompleted:
        return 'meetup_completed';
      case MatchActivityType.memoryAdded:
        return 'memory_added';
      case MatchActivityType.photoShared:
        return 'photo_shared';
    }
  }
}
