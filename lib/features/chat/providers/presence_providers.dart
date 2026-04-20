import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/app_providers.dart';

/// Online count provider for a specific chat.
/// Polls the REST endpoint for online member count.
final onlineCountProvider =
    FutureProvider.family<OnlineCountData, int>((ref, chatId) async {
  final api = ref.watch(apiClientProvider);

  try {
    return await api.getOnlineCount(chatId);
  } catch (_) {
    return const OnlineCountData(
      onlineCount: 0,
      totalParticipants: 0,
    );
  }
});
