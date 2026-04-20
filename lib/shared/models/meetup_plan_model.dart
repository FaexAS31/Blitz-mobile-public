/// Status of a meetup plan.
enum MeetupPlanStatus { proposed, accepted, confirmed, completed, cancelled }

/// Model for a meetup plan between matched groups.
class MeetupPlanModel {
  final int? id;
  final String? url;
  final String? match;
  final String? proposedBy;
  final String title;
  final DateTime? scheduledAt;
  final String locationName;
  final String locationAddress;
  final Map<String, dynamic>? locationCoords;
  final MeetupPlanStatus status;
  final String notes;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MeetupPlanModel({
    this.id,
    this.url,
    this.match,
    this.proposedBy,
    this.title = '',
    this.scheduledAt,
    this.locationName = '',
    this.locationAddress = '',
    this.locationCoords,
    this.status = MeetupPlanStatus.proposed,
    this.notes = '',
    this.metadata,
    this.createdAt,
    this.updatedAt,
  });

  factory MeetupPlanModel.fromJson(Map<String, dynamic> json) {
    return MeetupPlanModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      match: json['match'] as String?,
      proposedBy: json['proposed_by'] as String?,
      title: json['title'] as String? ?? '',
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.parse(json['scheduled_at'] as String)
          : null,
      locationName: json['location_name'] as String? ?? '',
      locationAddress: json['location_address'] as String? ?? '',
      locationCoords: json['location_coords'] as Map<String, dynamic>?,
      status: _parseStatus(json['status'] as String?),
      notes: json['notes'] as String? ?? '',
      metadata: json['metadata'] as Map<String, dynamic>?,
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
      if (match != null) 'match': match,
      if (proposedBy != null) 'proposed_by': proposedBy,
      'title': title,
      if (scheduledAt != null) 'scheduled_at': scheduledAt!.toIso8601String(),
      if (locationName.isNotEmpty) 'location_name': locationName,
      if (locationAddress.isNotEmpty) 'location_address': locationAddress,
      if (locationCoords != null) 'location_coords': locationCoords,
      'status': status.name,
      if (notes.isNotEmpty) 'notes': notes,
    };
  }

  /// Display-friendly status label.
  String get statusLabel {
    switch (status) {
      case MeetupPlanStatus.proposed:
        return 'Proposed';
      case MeetupPlanStatus.accepted:
        return 'Accepted';
      case MeetupPlanStatus.confirmed:
        return 'Confirmed';
      case MeetupPlanStatus.completed:
        return 'Completed';
      case MeetupPlanStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Formatted date and time for display.
  String get scheduledAtDisplay {
    if (scheduledAt == null) return 'No date set';
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hour = scheduledAt!.hour;
    final minute = scheduledAt!.minute.toString().padLeft(2, '0');
    final amPm = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${months[scheduledAt!.month - 1]} ${scheduledAt!.day} at $hour12:$minute $amPm';
  }

  /// Whether this plan can be accepted/confirmed.
  bool get isActionable =>
      status == MeetupPlanStatus.proposed || status == MeetupPlanStatus.accepted;

  static MeetupPlanStatus _parseStatus(String? value) {
    switch (value) {
      case 'proposed':
        return MeetupPlanStatus.proposed;
      case 'accepted':
        return MeetupPlanStatus.accepted;
      case 'confirmed':
        return MeetupPlanStatus.confirmed;
      case 'completed':
        return MeetupPlanStatus.completed;
      case 'cancelled':
        return MeetupPlanStatus.cancelled;
      default:
        return MeetupPlanStatus.proposed;
    }
  }
}
