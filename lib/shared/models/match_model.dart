/// Status of a Match between two groups.
enum MatchStatus { pending, active, chatting, met, past, expired, cancelled }

/// Match model - represents a match between two groups after mutual interest.
class MatchModel {
  final int? id;
  final String? url;
  final String? blitz1; // hyperlinked URL to first Blitz
  final String? blitz2; // hyperlinked URL to second Blitz
  final MatchStatus status;
  final DateTime? matchedAt;
  final String? chat; // hyperlinked URL to Chat
  final Map<String, dynamic>? meetingLocation;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isMuted;
  final String? userAName;
  final String? userAPhoto;
  final String? userBName;
  final String? userBPhoto;

  const MatchModel({
    this.id,
    this.url,
    this.blitz1,
    this.blitz2,
    this.status = MatchStatus.active,
    this.matchedAt,
    this.chat,
    this.meetingLocation,
    this.metadata,
    this.createdAt,
    this.updatedAt,
    this.isMuted = false,
    this.userAName,
    this.userAPhoto,
    this.userBName,
    this.userBPhoto,
  });

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    return MatchModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      blitz1: json['blitz_1'] as String?,
      blitz2: json['blitz_2'] as String?,
      status: _parseStatus(json['status'] as String?),
      matchedAt: json['matched_at'] != null
          ? DateTime.tryParse(json['matched_at'].toString())
          : null,
      chat: json['chat'] as String?,
      meetingLocation: json['meeting_location'] as Map<String, dynamic>?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      isMuted: json['is_muted'] as bool? ?? false,
      userAName: json['user_a_name'] as String?,
      userAPhoto: json['user_a_photo'] as String?,
      userBName: json['user_b_name'] as String?,
      userBPhoto: json['user_b_photo'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (blitz1 != null) 'blitz_1': blitz1,
      if (blitz2 != null) 'blitz_2': blitz2,
      'status': status.name,
      if (matchedAt != null) 'matched_at': matchedAt!.toIso8601String(),
      if (chat != null) 'chat': chat,
      if (meetingLocation != null) 'meeting_location': meetingLocation,
      if (metadata != null) 'metadata': metadata,
      if (userAName != null) 'user_a_name': userAName,
      if (userAPhoto != null) 'user_a_photo': userAPhoto,
      if (userBName != null) 'user_b_name': userBName,
      if (userBPhoto != null) 'user_b_photo': userBPhoto,
    };
  }

  MatchModel copyWith({
    int? id,
    String? url,
    String? blitz1,
    String? blitz2,
    MatchStatus? status,
    DateTime? matchedAt,
    String? chat,
    Map<String, dynamic>? meetingLocation,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isMuted,
    String? userAName,
    String? userAPhoto,
    String? userBName,
    String? userBPhoto,
  }) {
    return MatchModel(
      id: id ?? this.id,
      url: url ?? this.url,
      blitz1: blitz1 ?? this.blitz1,
      blitz2: blitz2 ?? this.blitz2,
      status: status ?? this.status,
      matchedAt: matchedAt ?? this.matchedAt,
      chat: chat ?? this.chat,
      meetingLocation: meetingLocation ?? this.meetingLocation,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isMuted: isMuted ?? this.isMuted,
      userAName: userAName ?? this.userAName,
      userAPhoto: userAPhoto ?? this.userAPhoto,
      userBName: userBName ?? this.userBName,
      userBPhoto: userBPhoto ?? this.userBPhoto,
    );
  }

  /// Resolve ID from explicit field or extract from URL as fallback.
  /// Returns null only if both are missing.
  int? get resolvedId {
    if (id != null) return id;
    if (url == null) return null;
    try {
      final segment = Uri.parse(url!).pathSegments.where((s) => s.isNotEmpty).last;
      return int.tryParse(segment);
    } catch (_) {
      return null;
    }
  }

  /// Check if this match is currently active (not past/expired/cancelled).
  bool get isActive {
    return status == MatchStatus.active ||
        status == MatchStatus.chatting ||
        status == MatchStatus.pending;
  }

  /// Check if the match is in a state where chat is available.
  bool get canChat {
    return status == MatchStatus.active ||
        status == MatchStatus.chatting ||
        status == MatchStatus.met;
  }

  /// Format matched date for display (e.g., "Matched Jan 20").
  String get matchedAtDisplay {
    if (matchedAt == null) return '';
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return 'Matched ${months[matchedAt!.month - 1]} ${matchedAt!.day}';
  }

  /// Calculate days since match.
  int get daysSinceMatch {
    if (matchedAt == null) return 0;
    return DateTime.now().difference(matchedAt!).inDays;
  }

  static MatchStatus _parseStatus(String? value) {
    switch (value) {
      case 'pending':
        return MatchStatus.pending;
      case 'active':
        return MatchStatus.active;
      case 'chatting':
        return MatchStatus.chatting;
      case 'met':
        return MatchStatus.met;
      case 'past':
        return MatchStatus.past;
      case 'expired':
        return MatchStatus.expired;
      case 'cancelled':
        return MatchStatus.cancelled;
      default:
        return MatchStatus.active;
    }
  }
}
