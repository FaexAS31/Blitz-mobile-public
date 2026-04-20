import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../shared/models/models.dart';

/// Fetch all memories for a specific match, enriched with photos.
final memoriesForMatchProvider =
    FutureProvider.autoDispose.family<List<MemoryModel>, int>((ref, matchId) async {
  final api = ref.watch(apiClientProvider);

  final memoriesJson = await api.getMemoriesForMatch(matchId);
  final memories = memoriesJson
      .map((e) => MemoryModel.fromJson(e))
      .toList();

  // Sort chronologically (newest first)
  memories.sort((a, b) {
    final aDate = a.eventDate ?? a.createdAt ?? DateTime(2000);
    final bDate = b.eventDate ?? b.createdAt ?? DateTime(2000);
    return bDate.compareTo(aDate);
  });

  return memories;
});
