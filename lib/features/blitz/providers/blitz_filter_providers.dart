import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'blitz_providers.dart';

/// Filter criteria for discoverable blitzes.
class BlitzFilter {
  final Set<String> selectedActivities;
  final int? minGroupSize;
  final int? maxGroupSize;

  const BlitzFilter({
    this.selectedActivities = const {},
    this.minGroupSize,
    this.maxGroupSize,
  });

  bool get isActive =>
      selectedActivities.isNotEmpty ||
      minGroupSize != null ||
      maxGroupSize != null;

  int get activeCount {
    int count = selectedActivities.length;
    if (minGroupSize != null || maxGroupSize != null) count++;
    return count;
  }

  BlitzFilter copyWith({
    Set<String>? selectedActivities,
    int? minGroupSize,
    int? maxGroupSize,
    bool clearSizeFilter = false,
  }) {
    return BlitzFilter(
      selectedActivities: selectedActivities ?? this.selectedActivities,
      minGroupSize: clearSizeFilter ? null : (minGroupSize ?? this.minGroupSize),
      maxGroupSize: clearSizeFilter ? null : (maxGroupSize ?? this.maxGroupSize),
    );
  }

  static const empty = BlitzFilter();
}

/// Global filter state for blitz discovery.
final blitzFilterProvider = StateProvider<BlitzFilter>((ref) {
  return BlitzFilter.empty;
});

/// Filtered enriched blitzes based on current filter state.
final filteredEnrichedBlitzesProvider =
    FutureProvider.family<List<EnrichedBlitz>, String?>((ref, excludeGroupUrl) async {
  final blitzes = await ref.watch(
    enrichedDiscoverableBlitzesProvider(excludeGroupUrl).future,
  );
  final filter = ref.watch(blitzFilterProvider);

  if (!filter.isActive) return blitzes;

  return blitzes.where((blitz) {
    // Activity filter
    if (filter.selectedActivities.isNotEmpty) {
      final activity = blitz.blitz.activityType?.toLowerCase() ?? '';
      if (activity.isEmpty ||
          !filter.selectedActivities.contains(activity)) {
        return false;
      }
    }

    // Group size filter
    final memberCount = blitz.memberCount;
    if (filter.minGroupSize != null && memberCount < filter.minGroupSize!) {
      return false;
    }
    if (filter.maxGroupSize != null && memberCount > filter.maxGroupSize!) {
      return false;
    }

    return true;
  }).toList();
});
