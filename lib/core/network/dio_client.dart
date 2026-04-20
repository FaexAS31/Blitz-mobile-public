import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_constants.dart';
import '../database/database_service.dart';
import '../exceptions/app_exceptions.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      headers: {'Content-Type': 'application/json'},
    ),
  );

  // Add interceptors in order
  dio.interceptors.addAll([
    _UrlNormalizerInterceptor(ApiConstants.baseUrl),
    _AuthInterceptor(dio),
    if (kDebugMode) _DebugLogInterceptor(),
  ]);

  return dio;
});

/// Interceptor that rewrites absolute API URLs to relative paths.
/// DRF's HyperlinkedModelSerializer returns URLs like "http://localhost:8000/api/users/1/"
/// but on physical devices, "localhost" is unreachable. This strips the host so Dio
/// uses its configured baseUrl instead.
class _UrlNormalizerInterceptor extends Interceptor {
  _UrlNormalizerInterceptor(this._baseUrl);

  final String _baseUrl;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final path = options.path;
    // Only rewrite if the path is an absolute http(s) URL that differs from baseUrl
    if (path.startsWith('http://') || path.startsWith('https://')) {
      final uri = Uri.parse(path);
      final baseUri = Uri.parse(_baseUrl);
      // If the hosts differ, rewrite to relative path
      if (uri.host != baseUri.host || uri.port != baseUri.port) {
        var relativePath = uri.path;
        // Strip /api prefix since baseUrl already includes it
        if (relativePath.startsWith('/api')) {
          relativePath = relativePath.substring(4);
        }
        options.path = relativePath;
      }
    }
    handler.next(options);
  }
}

/// Combined auth + error interceptor.
///
/// Uses [QueuedInterceptor] to serialize concurrent 401 handling so only one
/// token refresh happens at a time. On 401:
///   1. Force-refresh the Firebase ID token
///   2. Retry the original request once
///   3. If retry also 401 → sign out
class _AuthInterceptor extends QueuedInterceptor {
  _AuthInterceptor(this._dio);

  final Dio _dio;
  Completer<bool>? _refreshCompleter;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final token = await user.getIdToken();
        options.headers['Authorization'] = 'Bearer $token';
      } catch (e) {
        debugPrint('[Auth] Failed to get auth token: $e');
        return handler.reject(
          DioException(requestOptions: options, error: 'Auth token unavailable: $e'),
        );
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;

    // On 403 with no credentials, sign out immediately
    if (statusCode == 403 &&
        err.requestOptions.extra['_retried'] != true) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('[Auth] 403 with no user — signing out');
        await DatabaseService.instance.clearAll();
        await FirebaseAuth.instance.signOut();
      }
    }

    // On 401, try refreshing the token and retrying once
    if (statusCode == 401 &&
        err.requestOptions.extra['_retried'] != true) {
      final refreshed = await _tryRefreshToken();
      if (refreshed) {
        try {
          // Retry with fresh token
          final opts = err.requestOptions;
          opts.extra['_retried'] = true;
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            final newToken = await user.getIdToken();
            opts.headers['Authorization'] = 'Bearer $newToken';
          }
          final response = await _dio.fetch(opts);
          return handler.resolve(response);
        } on DioException catch (retryErr) {
          // Retry failed — if still 401, sign out
          if (retryErr.response?.statusCode == 401) {
            debugPrint('[Auth] Retry still 401 — signing out');
            await DatabaseService.instance.clearAll();
            await FirebaseAuth.instance.signOut();
          }
          final appException = mapDioException(retryErr);
          return handler.reject(
            DioException(
              requestOptions: retryErr.requestOptions,
              response: retryErr.response,
              type: retryErr.type,
              error: appException,
              stackTrace: retryErr.stackTrace,
              message: appException.message,
            ),
          );
        }
      } else {
        // Refresh failed — sign out
        debugPrint('[Auth] Token refresh failed — signing out');
        await DatabaseService.instance.clearAll();
        await FirebaseAuth.instance.signOut();
      }
    }

    // Map to typed exception and reject
    final appException = mapDioException(err);
    debugPrint('API Error: ${appException.message}');
    if (appException.details != null) {
      debugPrint('  Details: ${appException.details}');
    }
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: appException,
        stackTrace: err.stackTrace,
        message: appException.message,
      ),
    );
  }

  /// Mutex-based token refresh. Only one refresh runs at a time;
  /// concurrent callers await the same Completer.
  Future<bool> _tryRefreshToken() async {
    // If a refresh is already in progress, wait for it
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _refreshCompleter!.complete(false);
        return false;
      }
      await user.getIdToken(true); // force refresh
      debugPrint('[Auth] Token refreshed successfully');
      _refreshCompleter!.complete(true);
      return true;
    } catch (e) {
      debugPrint('[Auth] Token refresh error: $e');
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }
}

/// Debug logging interceptor (only in debug mode).
class _DebugLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('');
    debugPrint('\u250c\u2500 REQUEST [${options.method}] ${options.uri}');
    if (options.data != null) {
      debugPrint('\u2502 Data: ${_truncate(options.data.toString(), 500)}');
    }
    if (options.queryParameters.isNotEmpty) {
      debugPrint('\u2502 Query: ${options.queryParameters}');
    }
    debugPrint('\u2514\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('');
    debugPrint('\u250c\u2500 RESPONSE [${response.statusCode}] ${response.requestOptions.uri}');
    debugPrint('\u2502 Data: ${_truncate(response.data.toString(), 300)}');
    debugPrint('\u2514\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('');
    debugPrint('\u250c\u2500 ERROR [${err.response?.statusCode ?? 'N/A'}] ${err.requestOptions.uri}');
    debugPrint('\u2502 Type: ${err.type}');
    debugPrint('\u2502 Message: ${err.message}');
    if (err.response?.data != null) {
      debugPrint('\u2502 Data: ${_truncate(err.response!.data.toString(), 300)}');
    }
    debugPrint('\u2514\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500');
    handler.next(err);
  }

  String _truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}

/// Extension to extract typed exception from DioException.
extension DioExceptionExt on DioException {
  /// Gets the typed AppException from this DioException.
  /// Falls back to mapping the exception if not already typed.
  AppException get appException {
    if (error is AppException) return error as AppException;
    return mapDioException(this);
  }
}
