import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/coordination_websocket_service.dart';
import '../../../shared/models/models.dart';

/// Creates and manages a CoordinationWebSocketService for a given match ID.
final coordinationWsServiceProvider =
    Provider.family.autoDispose<CoordinationWebSocketService, int>(
        (ref, matchId) {
  final service = CoordinationWebSocketService(matchId: matchId);
  ref.onDispose(() => service.dispose());
  return service;
});

/// Coordination state that merges WS events with REST data.
/// Pass the coordination ID (not the match ID).
final coordinationStateProvider =
    FutureProvider.family<SoloCoordinationModel, int>((ref, coordId) async {
  final api = ref.watch(apiClientProvider);
  return api.getCoordination(coordId);
});

/// Notifier for coordination mutations (update preferences, mark ready, start).
class CoordinationNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Update coordination preferences.
  /// Canonical payload: { categories, time: { date, start_time, end_time }, zone: { name } }
  Future<SoloCoordinationModel> updatePreferences({
    required int coordId,
    required List<String> categories,
    Map<String, String>? time,
    Map<String, String>? zone,
  }) async {
    final api = ref.read(apiClientProvider);
    try {
      final result = await api.updateCoordinationPreferences(
        coordId,
        categories: categories,
        time: time,
        zone: zone,
      );
      ref.invalidate(coordinationStateProvider);
      return result;
    } catch (e, st) {
      debugPrint('updatePreferences failed: $e');
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  /// Mark the current user as ready.
  Future<SoloCoordinationModel> markReady(int coordId) async {
    final api = ref.read(apiClientProvider);
    try {
      final result = await api.markCoordinationReady(coordId);
      ref.invalidate(coordinationStateProvider);
      return result;
    } catch (e, st) {
      debugPrint('markReady failed: $e');
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  /// Start the Blitz from coordination.
  Future<Map<String, dynamic>> startBlitz(int coordId) async {
    final api = ref.read(apiClientProvider);
    try {
      final result = await api.startCoordinationBlitz(coordId);
      ref.invalidate(coordinationStateProvider);
      return result;
    } catch (e, st) {
      debugPrint('startBlitz failed: $e');
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }
}

final coordinationNotifierProvider =
    AsyncNotifierProvider<CoordinationNotifier, void>(CoordinationNotifier.new);
