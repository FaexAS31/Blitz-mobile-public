import 'dart:async';
import 'dart:math';

import '../exceptions/app_exceptions.dart';

/// Configuration for retry behavior with exponential backoff.
class RetryConfig {
  const RetryConfig({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 10),
    this.multiplier = 2.0,
    this.jitter = true,
  });

  /// Maximum number of retry attempts (including the initial attempt).
  final int maxAttempts;

  /// Initial delay before the first retry.
  final Duration initialDelay;

  /// Maximum delay between retries.
  final Duration maxDelay;

  /// Multiplier for exponential backoff.
  final double multiplier;

  /// Whether to add random jitter to delays to prevent thundering herd.
  final bool jitter;

  /// Default configuration for API calls.
  static const api = RetryConfig(
    maxAttempts: 3,
    initialDelay: Duration(milliseconds: 500),
    maxDelay: Duration(seconds: 8),
  );

  /// More aggressive retry for critical operations like registration.
  static const critical = RetryConfig(
    maxAttempts: 5,
    initialDelay: Duration(seconds: 1),
    maxDelay: Duration(seconds: 15),
  );

  /// Quick retry for non-critical reads.
  static const quick = RetryConfig(
    maxAttempts: 2,
    initialDelay: Duration(milliseconds: 300),
    maxDelay: Duration(seconds: 3),
  );
}

/// Result of a retry operation.
class RetryResult<T> {
  const RetryResult._({
    required this.success,
    this.data,
    this.error,
    this.stackTrace,
    required this.attempts,
  });

  factory RetryResult.success(T data, int attempts) => RetryResult._(
        success: true,
        data: data,
        attempts: attempts,
      );

  factory RetryResult.failure(Object error, StackTrace stackTrace, int attempts) =>
      RetryResult._(
        success: false,
        error: error,
        stackTrace: stackTrace,
        attempts: attempts,
      );

  final bool success;
  final T? data;
  final Object? error;
  final StackTrace? stackTrace;
  final int attempts;

  /// Unwrap the result, throwing if failed.
  T unwrap() {
    if (success && data != null) return data as T;
    if (error != null) throw error!;
    throw StateError('RetryResult has no data and no error');
  }

  /// Get data or return a default value.
  T dataOr(T defaultValue) => success && data != null ? data as T : defaultValue;

  /// Get the error as an AppException.
  AppException? get appException {
    if (error == null) return null;
    return error is AppException ? error as AppException : mapError(error!);
  }
}

/// Executes an async operation with exponential backoff retry.
///
/// Example:
/// ```dart
/// final result = await retryWithBackoff(
///   () => api.getCurrentUser(),
///   config: RetryConfig.api,
///   shouldRetry: RetryPredicates.networkOrServerErrors,
/// );
/// if (result.success) {
///   print('Got user after ${result.attempts} attempts');
/// } else {
///   ErrorHandler.showError(context, result.appException!);
/// }
/// ```
Future<RetryResult<T>> retryWithBackoff<T>(
  Future<T> Function() operation, {
  RetryConfig config = const RetryConfig(),
  bool Function(Object error)? shouldRetry,
  void Function(int attempt, Object error, Duration nextDelay)? onRetry,
}) async {
  final random = Random();
  Object? lastError;
  StackTrace? lastStackTrace;

  for (int attempt = 1; attempt <= config.maxAttempts; attempt++) {
    try {
      final result = await operation();
      return RetryResult.success(result, attempt);
    } catch (e, st) {
      lastError = e;
      lastStackTrace = st;

      // Convert to AppException for checking
      final appError = e is AppException ? e : mapError(e, st);

      // Check if we should retry this error
      final canRetry = shouldRetry?.call(e) ?? appError.isRecoverable;
      final hasMoreAttempts = attempt < config.maxAttempts;

      if (!canRetry || !hasMoreAttempts) {
        break;
      }

      // Calculate delay with exponential backoff
      var delay = config.initialDelay * pow(config.multiplier, attempt - 1);
      if (delay > config.maxDelay) {
        delay = config.maxDelay;
      }

      // Add jitter (0-25% of delay)
      if (config.jitter) {
        final jitterMs = (delay.inMilliseconds * 0.25 * random.nextDouble()).round();
        delay = Duration(milliseconds: delay.inMilliseconds + jitterMs);
      }

      onRetry?.call(attempt, e, delay);
      await Future.delayed(delay);
    }
  }

  return RetryResult.failure(lastError!, lastStackTrace!, config.maxAttempts);
}

/// Extension to easily retry on FutureProvider-like operations.
extension RetryFuture<T> on Future<T> {
  /// Retry this future with exponential backoff.
  Future<RetryResult<T>> withRetry({
    RetryConfig config = const RetryConfig(),
    bool Function(Object error)? shouldRetry,
  }) {
    return retryWithBackoff(
      () => this,
      config: config,
      shouldRetry: shouldRetry,
    );
  }
}

/// Common retry predicates.
class RetryPredicates {
  RetryPredicates._();

  /// Retry only on network-related errors (connection, timeout).
  static bool networkErrors(Object error) {
    if (error is NetworkException || error is TimeoutException) {
      return true;
    }
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('socketexception') ||
        errorStr.contains('connection') ||
        errorStr.contains('timeout') ||
        errorStr.contains('network') ||
        errorStr.contains('econnrefused');
  }

  /// Retry only on server errors (5xx status codes).
  static bool serverErrors(Object error) {
    if (error is ServerException) return true;
    final errorStr = error.toString();
    return errorStr.contains('500') ||
        errorStr.contains('502') ||
        errorStr.contains('503') ||
        errorStr.contains('504');
  }

  /// Retry on network OR server errors (most common case).
  static bool networkOrServerErrors(Object error) {
    return networkErrors(error) || serverErrors(error);
  }

  /// Retry on any recoverable error (uses AppException.isRecoverable).
  static bool recoverableErrors(Object error) {
    if (error is AppException) return error.isRecoverable;
    return networkOrServerErrors(error);
  }

  /// Never retry (for non-idempotent operations that shouldn't be retried).
  static bool never(Object error) => false;
}

/// Convenience function to run an operation with automatic retry and error mapping.
Future<T> runWithRetry<T>(
  Future<T> Function() operation, {
  RetryConfig config = RetryConfig.api,
  bool Function(Object error)? shouldRetry,
}) async {
  final result = await retryWithBackoff(
    operation,
    config: config,
    shouldRetry: shouldRetry ?? RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    return result.data as T;
  }

  // Throw typed exception
  throw result.appException ?? mapError(result.error!);
}
