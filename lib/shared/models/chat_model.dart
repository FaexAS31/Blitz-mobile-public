/// Chat model - represents a chat room between matched groups.
class ChatModel {
  final int? id;
  final String? url;
  final String? match; // hyperlinked URL to Match
  final String? matchName; // "Group1 & Group2" or partner name for display
  final int? matchId; // Match ID for navigation
  final int participantCount;
  final bool isActive;
  final bool isSolo;
  final int? soloMatchId;
  final int? groupId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final String? lastMessagePreview;
  final String? partnerPhoto;

  const ChatModel({
    this.id,
    this.url,
    this.match,
    this.matchName,
    this.matchId,
    this.participantCount = 0,
    this.isActive = true,
    this.isSolo = false,
    this.soloMatchId,
    this.groupId,
    this.createdAt,
    this.updatedAt,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.lastMessagePreview,
    this.partnerPhoto,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    return ChatModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      match: json['match'] as String?,
      matchName: json['match_name'] as String?,
      matchId: json['match_id'] as int?,
      participantCount: json['participant_count'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      isSolo: json['is_solo'] as bool? ?? false,
      soloMatchId: json['solo_match_id'] as int?,
      groupId: json['group_id'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      lastMessageAt: json['last_message_at'] != null
          ? DateTime.parse(json['last_message_at'] as String)
          : null,
      unreadCount: json['unread_count'] as int? ?? 0,
      lastMessagePreview: json['last_message_preview'] as String?,
      partnerPhoto: json['partner_photo'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (match != null) 'match': match,
      'is_active': isActive,
    };
  }

  ChatModel copyWith({
    int? id,
    String? url,
    String? match,
    String? matchName,
    int? matchId,
    int? participantCount,
    bool? isActive,
    bool? isSolo,
    int? soloMatchId,
    int? groupId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastMessageAt,
    int? unreadCount,
    String? lastMessagePreview,
    String? partnerPhoto,
  }) {
    return ChatModel(
      id: id ?? this.id,
      url: url ?? this.url,
      match: match ?? this.match,
      matchName: matchName ?? this.matchName,
      matchId: matchId ?? this.matchId,
      participantCount: participantCount ?? this.participantCount,
      isActive: isActive ?? this.isActive,
      isSolo: isSolo ?? this.isSolo,
      soloMatchId: soloMatchId ?? this.soloMatchId,
      groupId: groupId ?? this.groupId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      partnerPhoto: partnerPhoto ?? this.partnerPhoto,
    );
  }

  /// Display name for the chat (backend now always returns a useful name).
  String get displayName => matchName ?? 'Conversación';

  /// Format last message time for display.
  String get lastMessageTimeDisplay {
    if (lastMessageAt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(lastMessageAt!);

    if (diff.inMinutes < 1) return 'ahora';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${lastMessageAt!.day}/${lastMessageAt!.month}';
  }
}
