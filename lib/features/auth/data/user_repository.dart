import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../../core/utils/retry_helper.dart';
import '../../../shared/models/user_model.dart';

class UserRepository {
  UserRepository(this._dio);

  final Dio _dio;

  /// Gets the current authenticated user from the backend.
  /// The backend auto-creates the user on first authentication via Firebase.
  /// Returns null if not logged in, throws on network errors.
  Future<UserModel?> getCurrentBackendUser() async {
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser == null) return null;

    final response = await _dio.get('/users/me/');
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Gets the current user with automatic retry on network failures.
  Future<UserModel?> getCurrentBackendUserWithRetry() async {
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser == null) return null;

    final result = await retryWithBackoff(
      () async {
        final response = await _dio.get('/users/me/');
        return UserModel.fromJson(response.data as Map<String, dynamic>);
      },
      config: RetryConfig.api,
      shouldRetry: RetryPredicates.networkOrServerErrors,
    );

    return result.success ? result.data : null;
  }

  /// Ensures the backend user exists and returns it.
  /// The backend creates the user automatically on first authenticated request.
  Future<UserModel> ensureBackendUserExists() async {
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser == null) {
      throw Exception('No Firebase user logged in');
    }

    final result = await retryWithBackoff(
      () async {
        final response = await _dio.get('/users/me/');
        return UserModel.fromJson(response.data as Map<String, dynamic>);
      },
      config: RetryConfig.critical,
      shouldRetry: RetryPredicates.networkOrServerErrors,
    );

    if (result.success && result.data != null) {
      return result.data!;
    }

    throw result.error ?? Exception('Failed to get user after retries');
  }

  /// Updates first_name/last_name on the backend User so fullName isn't
  /// blank after auto-creation (backend JWT auth doesn't populate these).
  Future<void> updateUserName({
    required String userUrl,
    required String firstName,
    required String lastName,
  }) async {
    await _dio.patch(userUrl, data: {
      'first_name': firstName,
      'last_name': lastName,
    });
  }

  /// Creates or updates the backend Profile record with interests.
  /// PATCHes the user endpoint which handles Profile get_or_create server-side,
  /// avoiding "already exists" errors when a profile was auto-created.
  Future<void> createProfile({
    required String userUrl,
    required List<String> interests,
    String bio = '',
  }) async {
    await _dio.patch(userUrl, data: {
      'interests': interests,
      'bio': bio,
    });
  }

  /// Creates profile with automatic retry.
  Future<void> createProfileWithRetry({
    required String userUrl,
    required List<String> interests,
    String bio = '',
  }) async {
    final result = await retryWithBackoff(
      () => createProfile(
        userUrl: userUrl,
        interests: interests,
        bio: bio,
      ),
      config: RetryConfig.api,
      shouldRetry: RetryPredicates.networkOrServerErrors,
    );

    if (!result.success) {
      throw result.error ?? Exception('Failed to create profile after retries');
    }
  }
}
