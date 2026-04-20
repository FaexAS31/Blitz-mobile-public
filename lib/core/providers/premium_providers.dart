import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/models.dart';
import 'app_providers.dart';

/// Plan feature limits and capabilities.
///
/// For numeric limits, `-1` means unlimited (premium).
/// For boolean features, `true` means available.
class PlanFeatures {
  final int maxGroups;
  final int maxBlitzPerWeek;
  final int maxSwipesPerBlitz;
  final int maxSoloConnections;
  final bool advancedFilters;
  final bool voiceChat;
  final bool fullHeatMap;
  final bool detailedStats;
  final bool blurNotifications;

  const PlanFeatures({
    required this.maxGroups,
    required this.maxBlitzPerWeek,
    required this.maxSwipesPerBlitz,
    required this.maxSoloConnections,
    required this.advancedFilters,
    required this.voiceChat,
    required this.fullHeatMap,
    required this.detailedStats,
    required this.blurNotifications,
  });

  /// Free plan defaults matching backend FREE_DEFAULTS.
  static const free = PlanFeatures(
    maxGroups: 3,
    maxBlitzPerWeek: 3,
    maxSwipesPerBlitz: 10,
    maxSoloConnections: 5,
    advancedFilters: false,
    voiceChat: false,
    fullHeatMap: false,
    detailedStats: false,
    blurNotifications: true,
  );

  /// Check if the user can perform an action given the current count.
  /// Returns `true` if under the limit, `false` if at or over.
  /// `-1` means unlimited.
  bool canCreate(String key, int currentCount) {
    final limit = _numericLimit(key);
    if (limit == -1) return true;
    return currentCount < limit;
  }

  int _numericLimit(String key) {
    switch (key) {
      case 'max_groups':
        return maxGroups;
      case 'max_blitz_per_week':
        return maxBlitzPerWeek;
      case 'max_swipes_per_blitz':
        return maxSwipesPerBlitz;
      case 'max_solo_connections':
        return maxSoloConnections;
      default:
        return -1;
    }
  }

  /// Whether a boolean feature is enabled.
  bool hasFeature(String key) {
    switch (key) {
      case 'advanced_filters':
        return advancedFilters;
      case 'voice_chat':
        return voiceChat;
      case 'full_heat_map':
        return fullHeatMap;
      case 'detailed_stats':
        return detailedStats;
      case 'blur_notifications':
        return blurNotifications;
      default:
        return false;
    }
  }

  factory PlanFeatures.fromMap(Map<String, dynamic> map) {
    return PlanFeatures(
      maxGroups: (map['max_groups'] as num?)?.toInt() ?? 3,
      maxBlitzPerWeek: (map['max_blitz_per_week'] as num?)?.toInt() ?? 3,
      maxSwipesPerBlitz: (map['max_swipes_per_blitz'] as num?)?.toInt() ?? 10,
      maxSoloConnections: (map['max_solo_connections'] as num?)?.toInt() ?? 5,
      advancedFilters: map['advanced_filters'] as bool? ?? false,
      voiceChat: map['voice_chat'] as bool? ?? false,
      fullHeatMap: map['full_heat_map'] as bool? ?? false,
      detailedStats: map['detailed_stats'] as bool? ?? false,
      blurNotifications: map['blur_notifications'] as bool? ?? true,
    );
  }
}

/// Whether the current user has an active premium subscription.
final isPremiumProvider = Provider<bool>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  return userAsync.maybeWhen(
    data: (user) => user?.isPremium ?? false,
    orElse: () => false,
  );
});

/// Current user's plan features (derived from UserModel.planFeatures).
final planFeaturesProvider = Provider<PlanFeatures>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  return userAsync.maybeWhen(
    data: (user) {
      if (user == null || user.planFeatures.isEmpty) {
        return PlanFeatures.free;
      }
      return PlanFeatures.fromMap(user.planFeatures);
    },
    orElse: () => PlanFeatures.free,
  );
});

/// Detailed stats for premium users. Returns null if not premium.
final detailedStatsProvider =
    FutureProvider<DetailedStatsModel?>((ref) async {
  final isPremium = ref.watch(isPremiumProvider);
  if (!isPremium) return null;

  final api = ref.watch(apiClientProvider);
  final data = await api.getDetailedStats();
  return DetailedStatsModel.fromJson(data);
});
