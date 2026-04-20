import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/retry_helper.dart';
import '../../../shared/models/models.dart';

/// All chats for the current user.
final userChatsProvider = FutureProvider<List<ChatModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(chatCacheProvider);

  // Try cache first
  List<ChatModel>? cached;
  try {
    cached = await cache.getAll();
  } catch (e) {
    debugPrint('[Cache] Error reading chat cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getChats(),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    final data = result.data ?? [];
    try {
      await cache.putAll(data);
    } catch (e) {
      debugPrint('[Cache] Error writing chat cache: $e');
    }
    return data;
  }

  // API failed — return cached data if available
  if (cached != null && cached.isNotEmpty) {
    debugPrint('[Cache] Returning ${cached.length} cached chats (API failed)');
    return cached;
  }

  return [];
});

/// Chats sorted by last message time.
final sortedChatsProvider = Provider<AsyncValue<List<ChatModel>>>((ref) {
  final chatsAsync = ref.watch(userChatsProvider);

  return chatsAsync.whenData((chats) {
    final sorted = List<ChatModel>.from(chats);
    sorted.sort((a, b) {
      final aTime = a.lastMessageAt ?? a.createdAt ?? DateTime(2000);
      final bTime = b.lastMessageAt ?? b.createdAt ?? DateTime(2000);
      return bTime.compareTo(aTime); // Most recent first
    });
    return sorted;
  });
});

/// Total unread message count across all chats.
final totalUnreadMessagesProvider = Provider<int>((ref) {
  final chatsAsync = ref.watch(userChatsProvider);
  return chatsAsync.when(
    data: (chats) => chats.fold(0, (sum, chat) => sum + chat.unreadCount),
    loading: () => 0,
    error: (_, _) => 0,
  );
});

/// Messages for a specific chat (by chat URL).
final chatMessagesProvider =
    FutureProvider.autoDispose.family<List<MessageModel>, String>((ref, chatUrl) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(messageCacheProvider);

  // Try cache first
  List<MessageModel>? cached;
  try {
    cached = await cache.getForChat(chatUrl);
  } catch (e) {
    debugPrint('[Cache] Error reading message cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getMessages(chatUrl: chatUrl),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  List<MessageModel> messages;
  if (result.success) {
    messages = result.data ?? [];
    try {
      await cache.putAll(messages);
    } catch (e) {
      debugPrint('[Cache] Error writing message cache: $e');
    }
  } else if (cached != null && cached.isNotEmpty) {
    debugPrint('[Cache] Returning ${cached.length} cached messages (API failed)');
    messages = cached;
  } else {
    messages = [];
  }

  // Sort by createdAt ascending (oldest first)
  messages.sort((a, b) {
    final aTime = a.createdAt ?? DateTime(2000);
    final bTime = b.createdAt ?? DateTime(2000);
    return aTime.compareTo(bTime);
  });

  return messages;
});

/// Chat for a specific match (by match URL).
final matchChatProvider =
    FutureProvider.family<ChatModel?, String>((ref, matchUrl) async {
  final api = ref.watch(apiClientProvider);

  final result = await retryWithBackoff(
    () => api.getChatForMatch(matchUrl),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  return result.dataOr(null);
});

/// Notifier for sending messages and managing chat state.
class ChatNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Send a message to a chat.
  Future<MessageModel?> sendMessage({
    required String chatUrl,
    required String content,
    String messageType = 'text',
    Map<String, dynamic>? metadata,
  }) async {
    state = const AsyncValue.loading();

    try {
      final api = ref.read(apiClientProvider);
      final user = await ref.read(currentUserProvider.future);

      if (user?.url == null) {
        throw Exception('User not logged in');
      }

      final message = await api.sendMessage(
        chatUrl: chatUrl,
        senderUrl: user!.url!,
        content: content,
        messageType: messageType,
        metadata: metadata,
      );

      // Refresh messages for this chat
      ref.invalidate(chatMessagesProvider(chatUrl));
      ref.invalidate(userChatsProvider);

      state = const AsyncValue.data(null);
      return message;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  /// Get or create a chat for a match.
  Future<ChatModel?> getOrCreateChat(String matchUrl) async {
    state = const AsyncValue.loading();

    try {
      final api = ref.read(apiClientProvider);
      final chat = await api.getOrCreateChatForMatch(matchUrl);

      // Refresh chats list
      ref.invalidate(userChatsProvider);

      state = const AsyncValue.data(null);
      return chat;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  /// Mark all messages in a chat as read.
  Future<void> markAsRead(String chatUrl) async {
    try {
      final api = ref.read(apiClientProvider);
      await api.markMessagesAsRead(chatUrl);

      // Refresh to update unread counts
      ref.invalidate(userChatsProvider);
    } catch (_) {
      // Silent fail for marking as read
    }
  }
}

final chatNotifierProvider =
    AsyncNotifierProvider<ChatNotifier, void>(ChatNotifier.new);

/// Provider for polling new messages in active chat.
class MessagePollingNotifier extends StateNotifier<bool> {
  MessagePollingNotifier(this.ref) : super(false);

  final Ref ref;
  Timer? _timer;
  String? _activeChatUrl;

  /// Start polling for new messages.
  void startPolling(String chatUrl, {Duration interval = const Duration(seconds: 5)}) {
    _activeChatUrl = chatUrl;
    _timer?.cancel();
    state = true;

    _timer = Timer.periodic(interval, (_) {
      if (_activeChatUrl != null) {
        ref.invalidate(chatMessagesProvider(_activeChatUrl!));
      }
    });
  }

  /// Stop polling.
  void stopPolling() {
    _timer?.cancel();
    _timer = null;
    _activeChatUrl = null;
    state = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final messagePollingProvider =
    StateNotifierProvider<MessagePollingNotifier, bool>((ref) {
  return MessagePollingNotifier(ref);
});
