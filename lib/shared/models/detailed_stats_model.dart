/// Detailed user statistics returned by GET /api/users/detailed_stats/.
class DetailedStatsModel {
  final int totalBlitzes;
  final int totalLikes;
  final int totalSkips;
  final int totalSwipes;
  final int totalMatches;
  final double matchRate;
  final int totalMeetups;
  final int soloConnections;

  const DetailedStatsModel({
    this.totalBlitzes = 0,
    this.totalLikes = 0,
    this.totalSkips = 0,
    this.totalSwipes = 0,
    this.totalMatches = 0,
    this.matchRate = 0,
    this.totalMeetups = 0,
    this.soloConnections = 0,
  });

  factory DetailedStatsModel.fromJson(Map<String, dynamic> json) {
    return DetailedStatsModel(
      totalBlitzes: json['total_blitzes'] as int? ?? 0,
      totalLikes: json['total_likes'] as int? ?? 0,
      totalSkips: json['total_skips'] as int? ?? 0,
      totalSwipes: json['total_swipes'] as int? ?? 0,
      totalMatches: json['total_matches'] as int? ?? 0,
      matchRate: (json['match_rate'] as num?)?.toDouble() ?? 0,
      totalMeetups: json['total_meetups'] as int? ?? 0,
      soloConnections: json['solo_connections'] as int? ?? 0,
    );
  }
}
