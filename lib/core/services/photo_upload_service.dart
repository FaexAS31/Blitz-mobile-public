import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Result of a photo upload operation.
class PhotoUploadResult {
  final String imageUrl;
  final String? thumbnailUrl;

  const PhotoUploadResult({
    required this.imageUrl,
    this.thumbnailUrl,
  });
}

/// Service for picking, compressing, and uploading photos to Firebase Storage.
class PhotoUploadService {
  final ImagePicker _picker = ImagePicker();
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Firebase UID for canonical storage paths (`profile/{uid}/`, `chat/{uid}/`).
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  // Compression settings — optimized for minimal Storage cost
  static const int _maxWidth = 800;
  static const int _maxHeight = 800;
  static const int _quality = 72;
  static const int _thumbnailSize = 150;
  static const int _thumbnailQuality = 55;

  // File size limits
  static const int _maxImageSizeBytes = 10 * 1024 * 1024; // 10 MB (pre-compression)
  static const int _maxAudioSizeBytes = 5 * 1024 * 1024; // 5 MB

  /// Validates that a file does not exceed the size limit.
  /// Throws [Exception] with a user-friendly message if too large.
  static void _validateFileSize(File file, int maxBytes, String fileType) {
    final sizeBytes = file.lengthSync();
    if (sizeBytes > maxBytes) {
      final maxMB = maxBytes ~/ (1024 * 1024);
      final actualMB = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      throw Exception(
        '$fileType is too large (${actualMB}MB). Maximum allowed is ${maxMB}MB.',
      );
    }
  }

  /// Pick an image from the specified source (camera or gallery).
  ///
  /// Returns the picked file or null if cancelled.
  Future<XFile?> pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      return image;
    } catch (e) {
      // Permission denied or other error
      return null;
    }
  }

  /// Compress an image file to reduce size before upload.
  ///
  /// Returns compressed image bytes or null on failure.
  Future<Uint8List?> compressImage(File file) async {
    try {
      final result = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: _maxWidth,
        minHeight: _maxHeight,
        quality: _quality,
        format: CompressFormat.jpeg,
      );
      return result;
    } catch (e) {
      // If compression fails, try to read original file
      try {
        return await file.readAsBytes();
      } catch (_) {
        return null;
      }
    }
  }

  /// Generate a thumbnail from an image file.
  ///
  /// Returns thumbnail bytes or null on failure.
  Future<Uint8List?> generateThumbnail(File file) async {
    try {
      final result = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: _thumbnailSize,
        minHeight: _thumbnailSize,
        quality: _thumbnailQuality,
        format: CompressFormat.jpeg,
      );
      return result;
    } catch (e) {
      return null;
    }
  }

  /// Upload a profile photo to Firebase Storage.
  ///
  /// [file] - The image file to upload
  /// [userId] - The user's ID (used for storage path)
  /// [isMainPhoto] - If true, stores at profile_photo path; otherwise in gallery/
  ///
  /// Returns the download URL of the uploaded image.
  Future<String> uploadProfilePhoto(
    File file,
    String userId, {
    bool isMainPhoto = true,
  }) async {
    _validateFileSize(file, _maxImageSizeBytes, 'Image');
    final bytes = await compressImage(file);
    if (bytes == null) {
      throw Exception('Failed to compress image');
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = isMainPhoto
        ? 'profile/$_uid/${timestamp}_profile.jpg'
        : 'profile/$_uid/${timestamp}_gallery.jpg';

    final ref = _storage.ref().child(path);
    final uploadTask = ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  /// Upload a photo with its thumbnail to Firebase Storage.
  ///
  /// Returns both the full image URL and thumbnail URL.
  Future<PhotoUploadResult> uploadWithThumbnail(
    File file,
    String userId,
  ) async {
    _validateFileSize(file, _maxImageSizeBytes, 'Image');
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    // Compress and upload main image
    final imageBytes = await compressImage(file);
    if (imageBytes == null) {
      throw Exception('Failed to compress image');
    }

    final imagePath = 'profile/$_uid/${timestamp}_gallery.jpg';
    final imageRef = _storage.ref().child(imagePath);
    final imageTask = imageRef.putData(
      imageBytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    final imageSnapshot = await imageTask;
    final imageUrl = await imageSnapshot.ref.getDownloadURL();

    // Generate and upload thumbnail
    String? thumbnailUrl;
    final thumbnailBytes = await generateThumbnail(file);
    if (thumbnailBytes != null) {
      final thumbPath = 'profile/$_uid/${timestamp}_gallery_thumb.jpg';
      final thumbRef = _storage.ref().child(thumbPath);
      final thumbTask = thumbRef.putData(
        thumbnailBytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final thumbSnapshot = await thumbTask;
      thumbnailUrl = await thumbSnapshot.ref.getDownloadURL();
    }

    return PhotoUploadResult(
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// Delete a photo from Firebase Storage by its URL.
  Future<void> deletePhoto(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      // File might not exist or URL is invalid, ignore
    }
  }

  /// Delete both a photo and its thumbnail.
  Future<void> deletePhotoWithThumbnail(String imageUrl, String? thumbnailUrl) async {
    await deletePhoto(imageUrl);
    if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) {
      await deletePhoto(thumbnailUrl);
    }
  }

  /// Upload a chat image to Firebase Storage.
  ///
  /// [file] - The image file to upload
  /// [chatId] - The chat's ID (used for storage path)
  ///
  /// Returns both the full image URL and thumbnail URL.
  Future<PhotoUploadResult> uploadChatImage(File file, int chatId) async {
    _validateFileSize(file, _maxImageSizeBytes, 'Image');
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    // Compress and upload main image
    final imageBytes = await compressImage(file);
    if (imageBytes == null) {
      throw Exception('Failed to compress image');
    }

    final imagePath = 'chat/$_uid/chat_image_$timestamp.jpg';
    final imageRef = _storage.ref().child(imagePath);
    final imageTask = imageRef.putData(
      imageBytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    final imageSnapshot = await imageTask;
    final imageUrl = await imageSnapshot.ref.getDownloadURL();

    // Generate and upload thumbnail
    String? thumbnailUrl;
    final thumbnailBytes = await generateThumbnail(file);
    if (thumbnailBytes != null) {
      final thumbPath = 'chat/$_uid/chat_image_${timestamp}_thumb.jpg';
      final thumbRef = _storage.ref().child(thumbPath);
      final thumbTask = thumbRef.putData(
        thumbnailBytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final thumbSnapshot = await thumbTask;
      thumbnailUrl = await thumbSnapshot.ref.getDownloadURL();
    }

    return PhotoUploadResult(
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// Upload a voice message audio file to Firebase Storage.
  ///
  /// [file] - The audio file to upload (.m4a)
  /// [chatId] - The chat's ID (used for storage path)
  /// [durationSeconds] - Duration of the audio in seconds
  ///
  /// Returns the download URL of the uploaded audio.
  Future<AudioUploadResult> uploadChatAudio(
    File file,
    int chatId, {
    required int durationSeconds,
  }) async {
    _validateFileSize(file, _maxAudioSizeBytes, 'Audio file');
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    // Read the audio file
    final audioBytes = await file.readAsBytes();

    // Upload to Firebase Storage
    final audioPath = 'chat/$_uid/chat_voice_$timestamp.m4a';
    final audioRef = _storage.ref().child(audioPath);
    final audioTask = audioRef.putData(
      audioBytes,
      SettableMetadata(contentType: 'audio/mp4'),
    );
    final audioSnapshot = await audioTask;
    final audioUrl = await audioSnapshot.ref.getDownloadURL();

    return AudioUploadResult(
      audioUrl: audioUrl,
      durationSeconds: durationSeconds,
      fileSizeBytes: audioBytes.length,
    );
  }
}

/// Result of an audio upload operation.
class AudioUploadResult {
  final String audioUrl;
  final int durationSeconds;
  final int fileSizeBytes;

  const AudioUploadResult({
    required this.audioUrl,
    required this.durationSeconds,
    required this.fileSizeBytes,
  });
}
