/// Coordination state progression for a Solo Match.
enum CoordinationState {
  awaitingPrefs,
  prefsPartial,
  prefsComplete,
  oneReady,
  bothReady,
  blitzStarted,
}

/// Solo Coordination model - tracks per-user preferences (categories, time, zone)
/// and readiness for starting a Blitz from a Solo Match.
class SoloCoordinationModel {
  final int? id;
  final String? url;
  final String? soloMatch; // hyperlinked URL

  // User URLs from parent SoloMatch (populated when available)
  final String? userA;
  final String? userB;

  // User A preferences
  final List<String> userACategories;
  final Map<String, dynamic>? userATime;
  final Map<String, dynamic>? userAZone;
  final bool userAReady;

  // User B preferences
  final List<String> userBCategories;
  final Map<String, dynamic>? userBTime;
  final Map<String, dynamic>? userBZone;
  final bool userBReady;

  final DateTime? createdAt;

  const SoloCoordinationModel({
    this.id,
    this.url,
    this.soloMatch,
    this.userA,
    this.userB,
    this.userACategories = const [],
    this.userATime,
    this.userAZone,
    this.userAReady = false,
    this.userBCategories = const [],
    this.userBTime,
    this.userBZone,
    this.userBReady = false,
    this.createdAt,
  });

  factory SoloCoordinationModel.fromJson(Map<String, dynamic> json) {
    return SoloCoordinationModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      soloMatch: json['solo_match'] as String?,
      userA: json['user_a'] as String?,
      userB: json['user_b'] as String?,
      userACategories: (json['user_a_categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      userATime: json['user_a_time'] is Map
          ? Map<String, dynamic>.from(json['user_a_time'] as Map)
          : null,
      userAZone: json['user_a_zone'] is Map
          ? Map<String, dynamic>.from(json['user_a_zone'] as Map)
          : null,
      userAReady: json['user_a_ready'] as bool? ?? false,
      userBCategories: (json['user_b_categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      userBTime: json['user_b_time'] is Map
          ? Map<String, dynamic>.from(json['user_b_time'] as Map)
          : null,
      userBZone: json['user_b_zone'] is Map
          ? Map<String, dynamic>.from(json['user_b_zone'] as Map)
          : null,
      userBReady: json['user_b_ready'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (soloMatch != null) 'solo_match': soloMatch,
      if (userA != null) 'user_a': userA,
      if (userB != null) 'user_b': userB,
      'user_a_categories': userACategories,
      if (userATime != null) 'user_a_time': userATime,
      if (userAZone != null) 'user_a_zone': userAZone,
      'user_a_ready': userAReady,
      'user_b_categories': userBCategories,
      if (userBTime != null) 'user_b_time': userBTime,
      if (userBZone != null) 'user_b_zone': userBZone,
      'user_b_ready': userBReady,
    };
  }

  /// Computed coordination state based on preferences and readiness.
  CoordinationState get coordinationState {
    if (userAReady && userBReady) return CoordinationState.bothReady;
    if (userAReady || userBReady) return CoordinationState.oneReady;

    final aHasPrefs = userACategories.isNotEmpty;
    final bHasPrefs = userBCategories.isNotEmpty;

    if (aHasPrefs && bHasPrefs) return CoordinationState.prefsComplete;
    if (aHasPrefs || bHasPrefs) return CoordinationState.prefsPartial;
    return CoordinationState.awaitingPrefs;
  }

  /// Check if a given user URL is user A in this coordination.
  /// Requires [userA] to be populated (e.g. from parent SoloMatch via copyWith).
  bool isUserA(String userUrl) {
    if (userA == null) return false;
    return userA == userUrl;
  }

  SoloCoordinationModel copyWith({
    int? id,
    String? url,
    String? soloMatch,
    String? userA,
    String? userB,
    List<String>? userACategories,
    Map<String, dynamic>? userATime,
    Map<String, dynamic>? userAZone,
    bool? userAReady,
    List<String>? userBCategories,
    Map<String, dynamic>? userBTime,
    Map<String, dynamic>? userBZone,
    bool? userBReady,
    DateTime? createdAt,
  }) {
    return SoloCoordinationModel(
      id: id ?? this.id,
      url: url ?? this.url,
      soloMatch: soloMatch ?? this.soloMatch,
      userA: userA ?? this.userA,
      userB: userB ?? this.userB,
      userACategories: userACategories ?? this.userACategories,
      userATime: userATime ?? this.userATime,
      userAZone: userAZone ?? this.userAZone,
      userAReady: userAReady ?? this.userAReady,
      userBCategories: userBCategories ?? this.userBCategories,
      userBTime: userBTime ?? this.userBTime,
      userBZone: userBZone ?? this.userBZone,
      userBReady: userBReady ?? this.userBReady,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
