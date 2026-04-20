/// Type of interaction between Blitz sessions.
enum BlitzInteractionType { like, skip }

/// Consensus status for a like interaction.
enum ConsensusStatus { notRequired, pending, approved, rejected }

/// BlitzInteraction model - represents a like/skip between two groups.
class BlitzInteractionModel {
  final int? id;
  final String? url;
  final String? fromBlitz; // hyperlinked URL
  final String? toBlitz; // hyperlinked URL
  final BlitzInteractionType interactionType;
  final bool requiresConsensus;
  final DateTime? createdAt;

  // Computed from backend
  final ConsensusStatus? consensusStatus;

  const BlitzInteractionModel({
    this.id,
    this.url,
    this.fromBlitz,
    this.toBlitz,
    this.interactionType = BlitzInteractionType.like,
    this.requiresConsensus = false,
    this.createdAt,
    this.consensusStatus,
  });

  factory BlitzInteractionModel.fromJson(Map<String, dynamic> json) {
    return BlitzInteractionModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      fromBlitz: json['from_blitz'] as String?,
      toBlitz: json['to_blitz'] as String?,
      interactionType: _parseInteractionType(json['interaction_type'] as String?),
      requiresConsensus: json['requires_consensus'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      consensusStatus: _parseConsensusStatus(json['consensus_status'] as String?),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (fromBlitz != null) 'from_blitz': fromBlitz,
      if (toBlitz != null) 'to_blitz': toBlitz,
      'interaction_type': interactionType.name,
      'requires_consensus': requiresConsensus,
    };
  }

  BlitzInteractionModel copyWith({
    int? id,
    String? url,
    String? fromBlitz,
    String? toBlitz,
    BlitzInteractionType? interactionType,
    bool? requiresConsensus,
    DateTime? createdAt,
    ConsensusStatus? consensusStatus,
  }) {
    return BlitzInteractionModel(
      id: id ?? this.id,
      url: url ?? this.url,
      fromBlitz: fromBlitz ?? this.fromBlitz,
      toBlitz: toBlitz ?? this.toBlitz,
      interactionType: interactionType ?? this.interactionType,
      requiresConsensus: requiresConsensus ?? this.requiresConsensus,
      createdAt: createdAt ?? this.createdAt,
      consensusStatus: consensusStatus ?? this.consensusStatus,
    );
  }

  static BlitzInteractionType _parseInteractionType(String? value) {
    switch (value) {
      case 'like':
        return BlitzInteractionType.like;
      case 'skip':
        return BlitzInteractionType.skip;
      default:
        return BlitzInteractionType.like;
    }
  }

  static ConsensusStatus? _parseConsensusStatus(String? value) {
    switch (value) {
      case 'not_required':
        return ConsensusStatus.notRequired;
      case 'pending':
        return ConsensusStatus.pending;
      case 'approved':
        return ConsensusStatus.approved;
      case 'rejected':
        return ConsensusStatus.rejected;
      default:
        return null;
    }
  }
}
