/// Type of entity being reported.
enum ReportType { user, group, match, message }

/// Reason for the report.
enum ReportReason { harassment, spam, inappropriate, fake, other }

/// Status of a report.
enum ReportStatus { pending, reviewed, resolved, dismissed }

/// Report model - a user-submitted report about inappropriate content/behavior.
class ReportModel {
  final int? id;
  final String? url;
  final String? reporter;
  final ReportType reportType;
  final int targetId;
  final ReportReason reason;
  final String description;
  final ReportStatus status;
  final DateTime? createdAt;

  const ReportModel({
    this.id,
    this.url,
    this.reporter,
    required this.reportType,
    required this.targetId,
    required this.reason,
    this.description = '',
    this.status = ReportStatus.pending,
    this.createdAt,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      reporter: json['reporter'] as String?,
      reportType: _parseReportType(json['report_type'] as String?),
      targetId: json['target_id'] as int? ?? 0,
      reason: _parseReason(json['reason'] as String?),
      description: json['description'] as String? ?? '',
      status: _parseStatus(json['status'] as String?),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'report_type': reportType.name,
      'target_id': targetId,
      'reason': reason.name,
      if (description.isNotEmpty) 'description': description,
    };
  }

  static ReportType _parseReportType(String? value) {
    switch (value) {
      case 'user':
        return ReportType.user;
      case 'group':
        return ReportType.group;
      case 'match':
        return ReportType.match;
      case 'message':
        return ReportType.message;
      default:
        return ReportType.user;
    }
  }

  static ReportReason _parseReason(String? value) {
    switch (value) {
      case 'harassment':
        return ReportReason.harassment;
      case 'spam':
        return ReportReason.spam;
      case 'inappropriate':
        return ReportReason.inappropriate;
      case 'fake':
        return ReportReason.fake;
      case 'other':
        return ReportReason.other;
      default:
        return ReportReason.other;
    }
  }

  static ReportStatus _parseStatus(String? value) {
    switch (value) {
      case 'pending':
        return ReportStatus.pending;
      case 'reviewed':
        return ReportStatus.reviewed;
      case 'resolved':
        return ReportStatus.resolved;
      case 'dismissed':
        return ReportStatus.dismissed;
      default:
        return ReportStatus.pending;
    }
  }
}
