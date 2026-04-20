import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/websocket_service.dart';

/// Provider for WebSocket service for a specific chat.
/// Auto-disposes when no longer in use.
final chatWebSocketProvider = Provider.family.autoDispose<ChatWebSocketService, int>(
  (ref, chatId) {
    final service = ChatWebSocketService(chatId: chatId);

    // Dispose the service when the provider is disposed
    ref.onDispose(() {
      service.dispose();
    });

    return service;
  },
);

/// State for tracking which users are currently typing in a chat.
/// Map of userId -> userName
final typingUsersProvider = StateProvider.family<Map<int, String>, int>(
  (ref, chatId) => {},
);

/// Provider for managing typing users with auto-clear functionality.
class TypingUsersNotifier extends StateNotifier<Map<int, String>> {
  TypingUsersNotifier() : super({});

  final Map<int, DateTime> _lastTypingTime = {};
  static const Duration _typingTimeout = Duration(seconds: 5);

  /// Update typing status for a user.
  void setTyping(int userId, String userName, bool isTyping) {
    if (isTyping) {
      state = {...state, userId: userName};
      _lastTypingTime[userId] = DateTime.now();
      _scheduleCleanup(userId);
    } else {
      final newState = Map<int, String>.from(state);
      newState.remove(userId);
      _lastTypingTime.remove(userId);
      state = newState;
    }
  }

  /// Remove a user from typing list.
  void removeTyping(int userId) {
    final newState = Map<int, String>.from(state);
    newState.remove(userId);
    _lastTypingTime.remove(userId);
    state = newState;
  }

  /// Clear all typing indicators.
  void clearAll() {
    state = {};
    _lastTypingTime.clear();
  }

  void _scheduleCleanup(int userId) {
    Future.delayed(_typingTimeout, () {
      final lastTime = _lastTypingTime[userId];
      if (lastTime != null &&
          DateTime.now().difference(lastTime) >= _typingTimeout) {
        removeTyping(userId);
      }
    });
  }
}

/// Provider for managing typing users in a specific chat.
final chatTypingUsersProvider =
    StateNotifierProvider.family<TypingUsersNotifier, Map<int, String>, int>(
  (ref, chatId) => TypingUsersNotifier(),
);

/// Provider for tracking WebSocket connection state.
final wsConnectionStateProvider = StateProvider.family<bool, int>(
  (ref, chatId) => false,
);

/// Provider for tracking read message IDs in a chat.
final readMessageIdsProvider = StateProvider.family<Set<int>, int>(
  (ref, chatId) => {},
);

/// Notifier for managing read receipts.
class ReadReceiptsNotifier extends StateNotifier<Map<int, Set<int>>> {
  ReadReceiptsNotifier() : super({});

  /// Mark messages as read by a user.
  void markAsReadBy(int userId, List<int> messageIds) {
    final newState = Map<int, Set<int>>.from(state);

    for (final messageId in messageIds) {
      if (!newState.containsKey(messageId)) {
        newState[messageId] = {};
      }
      newState[messageId] = {...newState[messageId]!, userId};
    }

    state = newState;
  }

  /// Get users who have read a specific message.
  Set<int> getReadBy(int messageId) {
    return state[messageId] ?? {};
  }

  /// Check if a message has been read by anyone.
  bool isRead(int messageId) {
    return state[messageId]?.isNotEmpty ?? false;
  }
}

/// Provider for managing read receipts in a specific chat.
/// Maps messageId -> Set of userIds who have read it.
final chatReadReceiptsProvider =
    StateNotifierProvider.family<ReadReceiptsNotifier, Map<int, Set<int>>, int>(
  (ref, chatId) => ReadReceiptsNotifier(),
);
