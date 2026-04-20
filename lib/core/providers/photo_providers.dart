import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/models.dart';
import '../services/photo_upload_service.dart';
import '../utils/retry_helper.dart';
import 'app_providers.dart';

/// Provider for the photo upload service.
final photoUploadServiceProvider = Provider<PhotoUploadService>((ref) {
  return PhotoUploadService();
});

/// Provider for the current user's gallery photos.
///
/// Returns an empty list if the user has no gallery photos.
/// Automatically refetches when invalidated.
final userGalleryPhotosProvider = FutureProvider<List<ProfilePhotoModel>>((ref) async {
  final api = ref.watch(apiClientProvider);

  final result = await retryWithBackoff(
    () => api.getProfilePhotos(),
    config: RetryConfig.quick,
    shouldRetry: RetryPredicates.networkOrServerErrors,
  );

  if (result.success) {
    return result.data ?? [];
  }

  // Gallery photos are not critical, return empty on error
  return [];
});

/// State notifier for managing photo upload state.
class PhotoUploadState {
  final bool isUploading;
  final double progress;
  final String? error;
  final String? uploadedUrl;

  const PhotoUploadState({
    this.isUploading = false,
    this.progress = 0.0,
    this.error,
    this.uploadedUrl,
  });

  PhotoUploadState copyWith({
    bool? isUploading,
    double? progress,
    String? error,
    String? uploadedUrl,
  }) {
    return PhotoUploadState(
      isUploading: isUploading ?? this.isUploading,
      progress: progress ?? this.progress,
      error: error,
      uploadedUrl: uploadedUrl,
    );
  }

  static const initial = PhotoUploadState();
}

class PhotoUploadNotifier extends StateNotifier<PhotoUploadState> {
  PhotoUploadNotifier() : super(PhotoUploadState.initial);

  void startUpload() {
    state = state.copyWith(isUploading: true, progress: 0.0, error: null);
  }

  void updateProgress(double progress) {
    state = state.copyWith(progress: progress);
  }

  void completeUpload(String url) {
    state = state.copyWith(
      isUploading: false,
      progress: 1.0,
      uploadedUrl: url,
    );
  }

  void setError(String error) {
    state = state.copyWith(isUploading: false, error: error);
  }

  void reset() {
    state = PhotoUploadState.initial;
  }
}

/// Provider for tracking photo upload state.
final photoUploadStateProvider =
    StateNotifierProvider.autoDispose<PhotoUploadNotifier, PhotoUploadState>((ref) {
  return PhotoUploadNotifier();
});

/// Maximum number of gallery photos allowed per user.
const maxGalleryPhotos = 6;

/// Provider that returns true if user can add more gallery photos.
final canAddMorePhotosProvider = Provider<bool>((ref) {
  final photosAsync = ref.watch(userGalleryPhotosProvider);
  return photosAsync.when(
    data: (photos) => photos.length < maxGalleryPhotos,
    loading: () => false,
    error: (_, _) => true, // Allow if we can't determine count
  );
});

/// Provider that returns the count of gallery photos.
final galleryPhotoCountProvider = Provider<int>((ref) {
  final photosAsync = ref.watch(userGalleryPhotosProvider);
  return photosAsync.when(
    data: (photos) => photos.length,
    loading: () => 0,
    error: (_, _) => 0,
  );
});
