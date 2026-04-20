/// Status of a Solo Match.
enum SoloMatchStatus {
  pending,
  matched,
  coordinating,
  ready,
  started,
  expired,
  cancelled,
}

/// Solo Match model - represents a 1-on-1 connection between two users
/// created via the Solo Mode swipe flow.
class SoloMatchModel {
  final int? id;
  final String? url;
  final String? userA; // hyperlinked URL
  final String? userB; // hyperlinked URL
  final String? userAName;
  final String? userBName;
  final String? userAPhoto;
  final String? userBPhoto;
  final SoloMatchStatus status;
  final DateTime? matchedAt;
  final DateTime? expiresAt;
  final String? coordination; // hyperlinked URL to SoloCoordination
  final int? coordinationId;
  final DateTime? createdAt;

  const SoloMatchModel({
    this.id,
    this.url,
    this.userA,
    this.userB,
    this.userAName,
    this.userBName,
    this.userAPhoto,
    this.userBPhoto,
    this.status = SoloMatchStatus.pending,
    this.matchedAt,
    this.expiresAt,
    this.coordination,
    this.coordinationId,
    this.createdAt,
  });

  factory SoloMatchModel.fromJson(Map<String, dynamic> json) {
    return SoloMatchModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      userA: json['user_a'] as String?,
      userB: json['user_b'] as String?,
      userAName: json['user_a_name'] as String?,
      userBName: json['user_b_name'] as String?,
      userAPhoto: json['user_a_photo'] as String?,
      userBPhoto: json['user_b_photo'] as String?,
      status: _parseStatus(json['status'] as String?),
      matchedAt: json['matched_at'] != null
          ? DateTime.tryParse(json['matched_at'].toString())
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      coordination: json['coordination'] as String?,
      coordinationId: json['coordination_id'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (userA != null) 'user_a': userA,
      if (userB != null) 'user_b': userB,
      'status': status.name,
      if (matchedAt != null) 'matched_at': matchedAt!.toIso8601String(),
      if (expiresAt != null) 'expires_at': expiresAt!.toIso8601String(),
      if (coordination != null) 'coordination': coordination,
    };
  }

  SoloMatchModel copyWith({
    int? id,
    String? url,
    String? userA,
    String? userB,
    String? userAName,
    String? userBName,
    String? userAPhoto,
    String? userBPhoto,
    SoloMatchStatus? status,
    DateTime? matchedAt,
    DateTime? expiresAt,
    String? coordination,
    int? coordinationId,
    DateTime? createdAt,
  }) {
    return SoloMatchModel(
      id: id ?? this.id,
      url: url ?? this.url,
      userA: userA ?? this.userA,
      userB: userB ?? this.userB,
      userAName: userAName ?? this.userAName,
      userBName: userBName ?? this.userBName,
      userAPhoto: userAPhoto ?? this.userAPhoto,
      userBPhoto: userBPhoto ?? this.userBPhoto,
      status: status ?? this.status,
      matchedAt: matchedAt ?? this.matchedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      coordination: coordination ?? this.coordination,
      coordinationId: coordinationId ?? this.coordinationId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Whether this match is in an active/actionable state.
  bool get isActive => status == SoloMatchStatus.matched ||
      status == SoloMatchStatus.coordinating ||
      status == SoloMatchStatus.ready;

  static SoloMatchStatus _parseStatus(String? value) {
    switch (value) {
      case 'pending':
        return SoloMatchStatus.pending;
      case 'matched':
        return SoloMatchStatus.matched;
      case 'coordinating':
        return SoloMatchStatus.coordinating;
      case 'ready':
        return SoloMatchStatus.ready;
      case 'started':
        return SoloMatchStatus.started;
      case 'expired':
        return SoloMatchStatus.expired;
      case 'cancelled':
        return SoloMatchStatus.cancelled;
      default:
        return SoloMatchStatus.pending;
    }
  }
}
