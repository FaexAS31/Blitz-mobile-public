import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/photo_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/constants/interests.dart';
import '../../../../shared/models/profile_photo_model.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../../../shared/widgets/photo_gallery_section.dart';
import '../../../../shared/widgets/photo_picker_sheet.dart';
import '../../../../shared/widgets/profile_avatar.dart';
import '../../../auth/providers/auth_providers.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() =>
      _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _selectedInterests = <String>{};
  final _bioController = TextEditingController();
  bool _loading = false;
  bool _loadingUser = true;
  String? _userUrl;
  String? _loadError;

  // Photo state
  String? _profilePhotoUrl;
  bool _uploadingProfilePhoto = false;
  final List<_PendingGalleryPhoto> _pendingGalleryPhotos = [];
  bool _uploadingGalleryPhoto = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserFromBackend();
      _loadSavedInterests();
    });
  }

  /// Pre-populate interests from registration if available.
  Future<void> _loadSavedInterests() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('signup_interests');
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() {
        _selectedInterests.addAll(saved);
      });
      // Clear so they don't persist forever
      await prefs.remove('signup_interests');
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  /// Loads the backend user by firebase_uid instead of relying on ephemeral state.
  Future<void> _loadUserFromBackend() async {
    setState(() {
      _loadingUser = true;
      _loadError = null;
    });

    try {
      // First try the cached backendUserUrlProvider (set during registration)
      final cachedUrl = ref.read(backendUserUrlProvider);
      if (cachedUrl != null) {
        setState(() {
          _userUrl = cachedUrl;
          _loadingUser = false;
        });
        return;
      }

      // If no cached URL, query backend by firebase_uid
      final user = await ref.read(userRepositoryProvider).ensureBackendUserExists();

      setState(() {
        _userUrl = user.url;
        _loadingUser = false;
      });

      // Cache it for future use
      ref.read(backendUserUrlProvider.notifier).state = user.url;
    } catch (e) {
      setState(() {
        _loadingUser = false;
        _loadError = ErrorMessages.fromError(e);
      });
    }
  }

  void _toggleInterest(String interest) {
    setState(() {
      if (_selectedInterests.contains(interest)) {
        _selectedInterests.remove(interest);
      } else {
        _selectedInterests.add(interest);
      }
    });
  }

  /// Pick and upload profile photo.
  Future<void> _pickProfilePhoto() async {
    final source = await PhotoPickerSheet.show(context);
    if (source == null) return;

    final service = ref.read(photoUploadServiceProvider);
    final file = await service.pickImage(source);
    if (file == null) return;

    setState(() => _uploadingProfilePhoto = true);

    try {
      // We need user ID for storage path - extract from URL or use firebase_uid
      final userId = _extractUserIdFromUrl(_userUrl);
      if (userId == null) {
        throw Exception('User not loaded');
      }

      final url = await service.uploadProfilePhoto(
        File(file.path),
        userId,
        isMainPhoto: true,
      );

      setState(() {
        _profilePhotoUrl = url;
        _uploadingProfilePhoto = false;
      });
    } catch (e) {
      setState(() => _uploadingProfilePhoto = false);
      if (mounted) {
        showErrorSnackBar(context, 'Failed to upload photo. Please try again.');
      }
    }
  }

  /// Pick and upload a gallery photo.
  Future<void> _addGalleryPhoto() async {
    if (_pendingGalleryPhotos.length >= maxGalleryPhotos) {
      showErrorSnackBar(context, 'Maximum $maxGalleryPhotos photos allowed.');
      return;
    }

    final source = await PhotoPickerSheet.show(context);
    if (source == null) return;

    final service = ref.read(photoUploadServiceProvider);
    final file = await service.pickImage(source);
    if (file == null) return;

    setState(() => _uploadingGalleryPhoto = true);

    try {
      final userId = _extractUserIdFromUrl(_userUrl);
      if (userId == null) {
        throw Exception('User not loaded');
      }

      final result = await service.uploadWithThumbnail(File(file.path), userId);

      setState(() {
        _pendingGalleryPhotos.add(_PendingGalleryPhoto(
          imageUrl: result.imageUrl,
          thumbnailUrl: result.thumbnailUrl,
          order: _pendingGalleryPhotos.length,
        ));
        _uploadingGalleryPhoto = false;
      });
    } catch (e) {
      setState(() => _uploadingGalleryPhoto = false);
      if (mounted) {
        showErrorSnackBar(context, 'Failed to upload photo. Please try again.');
      }
    }
  }

  /// Remove a pending gallery photo.
  void _removeGalleryPhoto(_PendingGalleryPhoto photo) {
    final service = ref.read(photoUploadServiceProvider);
    // Delete from storage (fire and forget)
    service.deletePhotoWithThumbnail(photo.imageUrl, photo.thumbnailUrl);
    setState(() {
      _pendingGalleryPhotos.remove(photo);
      // Reorder remaining photos
      for (var i = 0; i < _pendingGalleryPhotos.length; i++) {
        _pendingGalleryPhotos[i] = _pendingGalleryPhotos[i].copyWith(order: i);
      }
    });
  }

  /// Extract user ID from user URL (e.g., "http://host/api/users/123/")
  String? _extractUserIdFromUrl(String? url) {
    if (url == null) return null;
    final match = RegExp(r'/users/(\d+)/?').firstMatch(url);
    return match?.group(1);
  }

  /// Get user initials from Firebase auth or return default.
  String _getInitials() {
    final fbUser = ref.read(authStateProvider).valueOrNull;
    if (fbUser?.displayName != null && fbUser!.displayName!.isNotEmpty) {
      final parts = fbUser.displayName!.split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return fbUser.displayName![0].toUpperCase();
    }
    if (fbUser?.email != null && fbUser!.email!.isNotEmpty) {
      return fbUser.email![0].toUpperCase();
    }
    return '?';
  }

  Future<void> _finish() async {
    if (_selectedInterests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pick at least one interest'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    if (_userUrl == null) {
      // Try to load user again
      await _loadUserFromBackend();
      if (_userUrl == null) {
        showErrorSnackBar(
          context,
          'Could not connect to server. Please try again.',
          onRetry: _loadUserFromBackend,
        );
        return;
      }
    }

    setState(() => _loading = true);

    try {
      final api = ref.read(apiClientProvider);

      // 1. Update user's main profile photo if uploaded
      if (_profilePhotoUrl != null && _profilePhotoUrl!.isNotEmpty) {
        await api.updateUserProfilePhoto(_userUrl!, _profilePhotoUrl!);
      }

      // 2. Create profile with interests and bio
      await ref.read(userRepositoryProvider).createProfileWithRetry(
        userUrl: _userUrl!,
        interests: _selectedInterests.toList(),
        bio: _bioController.text.trim(),
      );

      // 3. Save gallery photos to backend
      for (final photo in _pendingGalleryPhotos) {
        await api.createProfilePhoto(
          imageUrl: photo.imageUrl,
          thumbnailUrl: photo.thumbnailUrl,
          order: photo.order,
        );
      }

      // Invalidate providers so they fetch fresh data
      ref.invalidate(currentProfileProvider);
      ref.invalidate(currentUserProvider);
      ref.invalidate(userGalleryPhotosProvider);

      if (mounted) {
        showSuccessSnackBar(context, 'Profile created!');
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        final message = ErrorMessages.forContext('profile_save', e);
        showErrorSnackBar(context, message, onRetry: _finish);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    // Show loading state while fetching user
    if (_loadingUser) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.accentCoral),
                const SizedBox(height: 16),
                Text(
                  'Setting up your profile...',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Show error state if user loading failed
    if (_loadError != null) {
      return Scaffold(
        body: SafeArea(
          child: ErrorState(
            message: 'Could not load your account',
            details: _loadError,
            icon: LucideIcons.userX,
            onRetry: _loadUserFromBackend,
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Almost there!',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _loading ? null : () => context.go('/home'),
                    child: Text(
                      'Skip',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: _loading
                            ? colors.textPlaceholder.withAlpha(128)
                            : colors.textPlaceholder,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  const SizedBox(height: 8),

                  // Profile Photo Section
                  Center(
                    child: Column(
                      children: [
                        ProfileAvatar(
                          imageUrl: _profilePhotoUrl,
                          initials: _getInitials(),
                          size: 110,
                          showEditBadge: true,
                          isLoading: _uploadingProfilePhoto,
                          onTap: _loading ? null : _pickProfilePhoto,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Add Profile Photo',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Gallery Photos Section
                  PhotoGallerySection(
                    photos: _pendingGalleryPhotos
                        .map((p) => ProfilePhotoModel(
                              imageUrl: p.imageUrl,
                              thumbnailUrl: p.thumbnailUrl,
                              order: p.order,
                            ))
                        .toList(),
                    onAddPhoto: _loading ? () {} : _addGalleryPhoto,
                    onDeletePhoto: (photo) {
                      final pending = _pendingGalleryPhotos.firstWhere(
                        (p) => p.imageUrl == photo.imageUrl,
                        orElse: () => _PendingGalleryPhoto(
                          imageUrl: photo.imageUrl,
                          thumbnailUrl: photo.thumbnailUrl,
                          order: photo.order,
                        ),
                      );
                      _removeGalleryPhoto(pending);
                    },
                    isLoading: _uploadingGalleryPhoto,
                    title: 'Add Photos',
                    subtitle: 'Optional \u2022 Up to 6',
                  ),

                  const SizedBox(height: 32),

                  // Divider
                  Container(
                    height: 1,
                    color: colors.borderSubtle,
                  ),

                  const SizedBox(height: 24),

                  Center(
                    child: Text(
                      'What are you into?',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Pick your interests so we can match you\nwith the right groups.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        height: 1.5,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Interest grid
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: profileInterests.map((interest) {
                      final selected =
                          _selectedInterests.contains(interest.id);
                      return GestureDetector(
                        onTap: _loading
                            ? null
                            : () => _toggleInterest(interest.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.accentCoral.withAlpha(20)
                                : colors.bgCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.accentCoral
                                  : colors.border,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                interest.emoji,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                interest.label,
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppColors.accentCoral
                                      : colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 28),

                  // Bio field
                  Text(
                    'Bio (optional)',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _bioController,
                    maxLines: 3,
                    maxLength: 150,
                    enabled: !_loading,
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      color: colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cuéntales a los grupos sobre ti...',
                      hintStyle: GoogleFonts.dmSans(
                        fontSize: 15,
                        color: colors.textPlaceholder,
                      ),
                      filled: true,
                      fillColor: colors.bgCard,
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.accentCoral),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),

            // Bottom CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Column(
                children: [
                  if (_selectedInterests.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        '${_selectedInterests.length} selected',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentCoral,
                        ),
                      ),
                    ),
                  _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCoral,
                          ),
                        )
                      : GradientButton(
                          text: "Let's Go",
                          icon: LucideIcons.rocket,
                          onPressed: _finish,
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Temporary holder for gallery photos before they're saved to backend.
class _PendingGalleryPhoto {
  const _PendingGalleryPhoto({
    required this.imageUrl,
    this.thumbnailUrl,
    required this.order,
  });

  final String imageUrl;
  final String? thumbnailUrl;
  final int order;

  _PendingGalleryPhoto copyWith({
    String? imageUrl,
    String? thumbnailUrl,
    int? order,
  }) {
    return _PendingGalleryPhoto(
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      order: order ?? this.order,
    );
  }
}
