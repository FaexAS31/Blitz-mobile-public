import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/models/meetup_plan_model.dart';

/// Meetup plans for a specific match by match ID.
final meetupPlansForMatchProvider =
    FutureProvider.family<List<MeetupPlanModel>, int>((ref, matchId) async {
  final api = ref.watch(apiClientProvider);

  try {
    final matchUrl = '${ApiConstants.baseUrl}/matches/$matchId/';
    return await api.getMeetupPlansForMatch(matchUrl);
  } catch (_) {
    return [];
  }
});
