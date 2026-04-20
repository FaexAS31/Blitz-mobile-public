/// Zone statistics for heat map display.
///
/// Represents aggregated activity data for a geographic zone.
class ZoneStatsModel {
  final int? id;
  final String? url;
  final String zoneId;
  final String zoneName;
  final double centerLat;
  final double centerLng;
  final int groupsLive;
  final int peopleCount;
  final int? peakHour;
  final Map<String, int> hourlyTrend;
  final String activityLevel;
  final DateTime? statsDate;
  final DateTime? updatedAt;

  const ZoneStatsModel({
    this.id,
    this.url,
    required this.zoneId,
    required this.zoneName,
    required this.centerLat,
    required this.centerLng,
    this.groupsLive = 0,
    this.peopleCount = 0,
    this.peakHour,
    this.hourlyTrend = const {},
    this.activityLevel = 'low',
    this.statsDate,
    this.updatedAt,
  });

  factory ZoneStatsModel.fromJson(Map<String, dynamic> json) {
    // Parse hourly trend from JSON
    Map<String, int> trend = {};
    if (json['hourly_trend'] != null) {
      final rawTrend = json['hourly_trend'] as Map<String, dynamic>;
      trend = rawTrend.map((k, v) => MapEntry(k, v as int? ?? 0));
    }

    return ZoneStatsModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      zoneId: json['zone_id'] as String? ?? '',
      zoneName: json['zone_name'] as String? ?? 'Unknown Zone',
      centerLat: _parseDouble(json['center_lat']),
      centerLng: _parseDouble(json['center_lng']),
      groupsLive: json['groups_live'] as int? ?? 0,
      peopleCount: json['people_count'] as int? ?? 0,
      peakHour: json['peak_hour'] as int?,
      hourlyTrend: trend,
      activityLevel: json['activity_level'] as String? ?? 'low',
      statsDate: json['stats_date'] != null
          ? DateTime.tryParse(json['stats_date'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (url != null) 'url': url,
      'zone_id': zoneId,
      'zone_name': zoneName,
      'center_lat': centerLat,
      'center_lng': centerLng,
      'groups_live': groupsLive,
      'people_count': peopleCount,
      if (peakHour != null) 'peak_hour': peakHour,
      'hourly_trend': hourlyTrend,
      'activity_level': activityLevel,
      if (statsDate != null) 'stats_date': statsDate!.toIso8601String().split('T')[0],
    };
  }

  ZoneStatsModel copyWith({
    int? id,
    String? url,
    String? zoneId,
    String? zoneName,
    double? centerLat,
    double? centerLng,
    int? groupsLive,
    int? peopleCount,
    int? peakHour,
    Map<String, int>? hourlyTrend,
    String? activityLevel,
    DateTime? statsDate,
    DateTime? updatedAt,
  }) {
    return ZoneStatsModel(
      id: id ?? this.id,
      url: url ?? this.url,
      zoneId: zoneId ?? this.zoneId,
      zoneName: zoneName ?? this.zoneName,
      centerLat: centerLat ?? this.centerLat,
      centerLng: centerLng ?? this.centerLng,
      groupsLive: groupsLive ?? this.groupsLive,
      peopleCount: peopleCount ?? this.peopleCount,
      peakHour: peakHour ?? this.peakHour,
      hourlyTrend: hourlyTrend ?? this.hourlyTrend,
      activityLevel: activityLevel ?? this.activityLevel,
      statsDate: statsDate ?? this.statsDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get formatted peak hour string (e.g., "8pm", "2am")
  String get peakHourDisplay {
    if (peakHour == null) return 'N/A';
    final hour = peakHour! % 12;
    final period = peakHour! >= 12 ? 'pm' : 'am';
    return '${hour == 0 ? 12 : hour}$period';
  }

  /// Get activity level as a numeric value (0-2) for sorting/comparison
  int get activityLevelValue {
    switch (activityLevel) {
      case 'high':
        return 2;
      case 'medium':
        return 1;
      default:
        return 0;
    }
  }

  /// Check if this zone is currently active (has live groups)
  bool get isActive => groupsLive > 0;

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  String toString() => 'ZoneStatsModel(zoneId: $zoneId, zoneName: $zoneName, groupsLive: $groupsLive)';
}
