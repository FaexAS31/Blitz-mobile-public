/// Location log entry for tracking activity in zones.
///
/// Records location events during Blitz sessions for heat map data.
class LocationLogModel {
  final int? id;
  final String? url;
  final String? blitz;
  final String? match;
  final double latitude;
  final double longitude;
  final String eventType;
  final DateTime createdAt;

  const LocationLogModel({
    this.id,
    this.url,
    this.blitz,
    this.match,
    required this.latitude,
    required this.longitude,
    required this.eventType,
    required this.createdAt,
  });

  factory LocationLogModel.fromJson(Map<String, dynamic> json) {
    return LocationLogModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      blitz: json['blitz'] as String?,
      match: json['match'] as String?,
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      eventType: json['event_type'] as String? ?? 'unknown',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (url != null) 'url': url,
      if (blitz != null) 'blitz': blitz,
      if (match != null) 'match': match,
      'latitude': latitude,
      'longitude': longitude,
      'event_type': eventType,
    };
  }

  LocationLogModel copyWith({
    int? id,
    String? url,
    String? blitz,
    String? match,
    double? latitude,
    double? longitude,
    String? eventType,
    DateTime? createdAt,
  }) {
    return LocationLogModel(
      id: id ?? this.id,
      url: url ?? this.url,
      blitz: blitz ?? this.blitz,
      match: match ?? this.match,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      eventType: eventType ?? this.eventType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  String toString() => 'LocationLogModel(lat: $latitude, lng: $longitude, event: $eventType)';
}

/// Event types for location logging
class LocationEventType {
  static const String blitzStart = 'blitz_start';
  static const String blitzEnd = 'blitz_end';
  static const String matchCreated = 'match_created';
  static const String checkIn = 'check_in';
  static const String heartbeat = 'heartbeat';
}
