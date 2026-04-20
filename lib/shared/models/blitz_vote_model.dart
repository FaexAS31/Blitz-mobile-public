/// Vote choice for group consensus.
enum BlitzVoteChoice { pending, approved, rejected }

/// BlitzVote model - represents a member's vote on a group like decision.
class BlitzVoteModel {
  final int? id;
  final String? url;
  final String? interaction; // hyperlinked URL to BlitzInteraction
  final String? user; // hyperlinked URL to User
  final BlitzVoteChoice vote;
  final DateTime? votedAt;
  final DateTime? createdAt;

  const BlitzVoteModel({
    this.id,
    this.url,
    this.interaction,
    this.user,
    this.vote = BlitzVoteChoice.pending,
    this.votedAt,
    this.createdAt,
  });

  factory BlitzVoteModel.fromJson(Map<String, dynamic> json) {
    return BlitzVoteModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      interaction: json['interaction'] as String?,
      user: json['user'] as String?,
      vote: _parseVote(json['vote'] as String?),
      votedAt: json['voted_at'] != null
          ? DateTime.parse(json['voted_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (interaction != null) 'interaction': interaction,
      if (user != null) 'user': user,
      'vote': vote.name,
      if (votedAt != null) 'voted_at': votedAt!.toIso8601String(),
    };
  }

  BlitzVoteModel copyWith({
    int? id,
    String? url,
    String? interaction,
    String? user,
    BlitzVoteChoice? vote,
    DateTime? votedAt,
    DateTime? createdAt,
  }) {
    return BlitzVoteModel(
      id: id ?? this.id,
      url: url ?? this.url,
      interaction: interaction ?? this.interaction,
      user: user ?? this.user,
      vote: vote ?? this.vote,
      votedAt: votedAt ?? this.votedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Check if vote has been cast.
  bool get hasVoted => vote != BlitzVoteChoice.pending;

  /// Check if vote was approved.
  bool get isApproved => vote == BlitzVoteChoice.approved;

  /// Check if vote was rejected.
  bool get isRejected => vote == BlitzVoteChoice.rejected;

  static BlitzVoteChoice _parseVote(String? value) {
    switch (value) {
      case 'pending':
        return BlitzVoteChoice.pending;
      case 'approved':
        return BlitzVoteChoice.approved;
      case 'rejected':
        return BlitzVoteChoice.rejected;
      default:
        return BlitzVoteChoice.pending;
    }
  }
}
