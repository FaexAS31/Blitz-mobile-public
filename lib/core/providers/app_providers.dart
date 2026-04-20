import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/models.dart';
import '../database/database_providers.dart';
import '../network/api_client.dart';
import '../network/dio_client.dart';
import '../services/connectivity_service.dart';
import '../utils/retry_helper.dart';

/// Central API client provider.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(dioProvider));
});

/// Exception thrown when a required resource is not found.
class ResourceNotFoundException implements Exception {
  const ResourceNotFoundException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Current backend user (fetched with retry, throws on failure).
///
/// Cache-first: returns cached user immediately if available, then refreshes
/// from API in the background. On API failure, falls back to cached data.
final currentUserProvider = FutureProvider<UserModel?>((ref) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(userCacheProvider);
  final firebaseUser = FirebaseAuth.instance.currentUser;

  // Try cache first
  UserModel? cached;
  if (firebaseUser != null) {
    try {
      cached = await cache.getCurrentUser(firebaseUser.uid);
    } catch (e) {
      debugPrint('[Cache] Error reading user cache: $e');
    }
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getCurrentUser(),
    config: RetryConfig.api,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success && result.data != null) {
    // Update cache with fresh data
    try {
      await cache.put(result.data!);
    } catch (e) {
      debugPrint('[Cache] Error writing user cache: $e');
    }
    return result.data;
  }

  // API failed — return cached data if available
  if (cached != null) {
    debugPrint('[Cache] Returning cached user (API failed)');
    return cached;
  }

  // No cache and no API — throw
  throw result.error ?? const ResourceNotFoundException('User not found');
});

/// Current user's profile (fetched with retry, depends on currentUserProvider).
///
/// Cache-first: returns cached profile if API fails.
final currentProfileProvider = FutureProvider<ProfileModel?>((ref) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user?.url == null) return null;

  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(profileCacheProvider);

  // Try cache first
  ProfileModel? cached;
  try {
    cached = await cache.getByUserUrl(user!.url!);
  } catch (e) {
    debugPrint('[Cache] Error reading profile cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getProfileForUser(user!.url!),
    config: RetryConfig.api,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success && result.data != null) {
    try {
      await cache.put(result.data!);
    } catch (e) {
      debugPrint('[Cache] Error writing profile cache: $e');
    }
    return result.data;
  }

  // Profile not found — lazy-provision one for this user.
  final errorStr = result.error?.toString().toLowerCase() ?? '';
  if (errorStr.contains('404') || errorStr.contains('not found')) {
    try {
      final created = await api.createProfileForUser(user!.url!);
      try {
        await cache.put(created);
      } catch (e) {
        debugPrint('[Cache] Error writing newly-created profile: $e');
      }
      return created;
    } catch (e) {
      debugPrint('[Profile] Lazy create failed: $e');
      return null;
    }
  }

  // API failed — return cached data if available
  if (cached != null) {
    debugPrint('[Cache] Returning cached profile (API failed)');
    return cached;
  }

  throw result.error ?? const ResourceNotFoundException('Profile not found');
});

/// All friendships for the current user (both directions).
final friendshipsProvider = FutureProvider<List<FriendshipModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(friendshipCacheProvider);

  // Try cache first
  List<FriendshipModel>? cached;
  try {
    cached = await cache.getAll();
  } catch (e) {
    debugPrint('[Cache] Error reading friendship cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getFriendships(),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    final data = result.data ?? [];
    try {
      await cache.putAll(data);
    } catch (e) {
      debugPrint('[Cache] Error writing friendship cache: $e');
    }
    return data;
  }

  // API failed — return cached data if available
  if (cached != null && cached.isNotEmpty) {
    debugPrint('[Cache] Returning ${cached.length} cached friendships (API failed)');
    return cached;
  }

  throw result.error ?? Exception('Failed to load friendships');
});

/// Groups the current user is a member of.
final userGroupsProvider = FutureProvider<List<GroupModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(groupCacheProvider);

  // Try cache first
  List<GroupModel>? cached;
  try {
    cached = await cache.getAll();
  } catch (e) {
    debugPrint('[Cache] Error reading group cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getGroups(),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    final data = result.data ?? [];
    try {
      await cache.putAll(data);
    } catch (e) {
      debugPrint('[Cache] Error writing group cache: $e');
    }
    return data;
  }

  // API failed — return cached data if available
  if (cached != null && cached.isNotEmpty) {
    debugPrint('[Cache] Returning ${cached.length} cached groups (API failed)');
    return cached;
  }

  throw result.error ?? Exception('Failed to load groups');
});

/// Notifications for the current user.
final notificationsProvider = FutureProvider<List<NotificationModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final cache = ref.watch(notificationCacheProvider);

  // Try cache first
  List<NotificationModel>? cached;
  try {
    cached = await cache.getAll();
  } catch (e) {
    debugPrint('[Cache] Error reading notification cache: $e');
  }

  // Fetch fresh from API
  final result = await retryWithBackoff(
    () => api.getNotifications(),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    final data = result.data ?? [];
    try {
      await cache.putAll(data);
    } catch (e) {
      debugPrint('[Cache] Error writing notification cache: $e');
    }
    return data;
  }

  // API failed — return cached data if available
  if (cached != null && cached.isNotEmpty) {
    debugPrint('[Cache] Returning ${cached.length} cached notifications (API failed)');
    return cached;
  }

  // Notifications are less critical, return empty on error
  return [];
});

/// Unread notification count.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final notificationsAsync = ref.watch(notificationsProvider);
  return notificationsAsync.when(
    data: (notifications) => notifications.where((n) => !n.isRead).length,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

/// Subscription status for the current user.
/// Gracefully defaults to Free plan on any error.
final subscriptionStatusProvider = FutureProvider<SubscriptionStatusData>((ref) async {
  final api = ref.watch(apiClientProvider);
  try {
    return await api.getSubscriptionStatus();
  } catch (_) {
    return const SubscriptionStatusData(
      hasSubscription: false,
      isPremium: false,
      isTrialing: false,
      plan: 'Free',
      status: 'none',
      cancelAtPeriodEnd: false,
    );
  }
});

/// Global connectivity service (singleton).
final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService();
  ref.onDispose(service.dispose);
  return service;
});

/// Provider to track if the app is in offline mode.
final isOfflineProvider = StateProvider<bool>((ref) => false);

/// Provider to track sync status for user data.
enum SyncStatus { idle, syncing, synced, error }

final userSyncStatusProvider = StateProvider<SyncStatus>((ref) => SyncStatus.idle);

/// Helper extension for AsyncValue to provide better error handling.
extension AsyncValueX<T> on AsyncValue<T> {
  /// Returns the error message if in error state, null otherwise.
  String? get errorMessage {
    return whenOrNull(error: (e, _) => e.toString());
  }

  /// Returns true if loading and has no previous data.
  bool get isInitialLoading => isLoading && !hasValue;

  /// Returns true if refreshing (loading but has previous data).
  bool get isRefreshing => isLoading && hasValue;
}
