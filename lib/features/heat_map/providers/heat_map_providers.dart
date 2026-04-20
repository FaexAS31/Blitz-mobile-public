import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/location_service.dart';
import '../../../shared/models/models.dart';

/// Time range options for the heat map.
enum HeatMapTimeRange {
  day24h(hours: 24, label: '24h', minCount: 1),
  week7d(hours: 168, label: '7d', minCount: 1),
  month30d(hours: 720, label: '30d', minCount: 1);

  const HeatMapTimeRange({
    required this.hours,
    required this.label,
    required this.minCount,
  });

  final int hours;
  final String label;
  final int minCount;
}

/// Provider for the selected time range.
final heatMapTimeRangeProvider = StateProvider<HeatMapTimeRange>((ref) {
  return HeatMapTimeRange.day24h;
});

/// Provider for the user's current location (for centering the map).
final userLocationProvider = FutureProvider<Position?>((ref) async {
  final locationService = LocationService();
  return locationService.getCurrentPosition();
});

/// Provider for real heat map data (aggregated Blitz locations).
/// Reacts to the selected time range.
final heatMapDataProvider = FutureProvider<HeatMapData>((ref) async {
  final api = ref.watch(apiClientProvider);
  final timeRange = ref.watch(heatMapTimeRangeProvider);
  return api.getHeatMapData(
    hours: timeRange.hours,
    minCount: timeRange.minCount,
    cellSize: 0.005, // ~500m radius
  );
});

/// Provider for fetching all zone statistics.
final zoneStatsProvider = FutureProvider<List<ZoneStatsModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getZoneStats();
});

/// Provider for fetching a specific zone's stats by name.
final zoneStatsByNameProvider = FutureProvider.autoDispose.family<ZoneStatsModel?, String>((ref, zoneName) async {
  final api = ref.watch(apiClientProvider);
  return api.getZoneStatsByName(zoneName);
});

/// Provider for heat map summary statistics.
final heatMapSummaryProvider = FutureProvider<Map<String, int>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getHeatMapSummary();
});

/// Provider for sorted zones (by activity level, descending).
final sortedZonesProvider = Provider<AsyncValue<List<ZoneStatsModel>>>((ref) {
  final zonesAsync = ref.watch(zoneStatsProvider);

  return zonesAsync.whenData((zones) {
    final sorted = List<ZoneStatsModel>.from(zones);
    sorted.sort((a, b) => b.activityLevelValue.compareTo(a.activityLevelValue));
    return sorted;
  });
});

/// Provider for only active zones (with live groups).
final activeZonesProvider = Provider<AsyncValue<List<ZoneStatsModel>>>((ref) {
  final zonesAsync = ref.watch(zoneStatsProvider);

  return zonesAsync.whenData((zones) {
    return zones.where((z) => z.isActive).toList();
  });
});

/// Provider for total people count across all zones.
final totalPeopleProvider = Provider<int>((ref) {
  final zonesAsync = ref.watch(zoneStatsProvider);
  return zonesAsync.maybeWhen(
    data: (zones) => zones.fold(0, (sum, z) => sum + z.peopleCount),
    orElse: () => 0,
  );
});

/// Provider for total active groups count.
final totalGroupsLiveProvider = Provider<int>((ref) {
  final zonesAsync = ref.watch(zoneStatsProvider);
  return zonesAsync.maybeWhen(
    data: (zones) => zones.fold(0, (sum, z) => sum + z.groupsLive),
    orElse: () => 0,
  );
});

/// State notifier for managing selected zone in heat map.
class SelectedZoneNotifier extends StateNotifier<String?> {
  SelectedZoneNotifier() : super(null);

  void selectZone(String zoneName) {
    state = zoneName;
  }

  void clearSelection() {
    state = null;
  }
}

final selectedZoneProvider = StateNotifierProvider<SelectedZoneNotifier, String?>((ref) {
  return SelectedZoneNotifier();
});
