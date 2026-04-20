import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/photo_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/retry_helper.dart';
import '../../../../shared/models/profile_photo_model.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/photo_gallery_section.dart';
import '../../../../shared/widgets/photo_picker_sheet.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/widgets/profile_avatar.dart';

const _availableInterests = [
  'Gaming',
  'Music',
  'Coffee',
  'Fitness',
  'Food',
  'Reading',
  'Art',
  'Movies',
  'Tech',
  'Outdoors',
  'Sports',
  'Photography',
  'Travel',
  'Dancing',
  'Cooking',
  'Hiking',
];

/// Screen for editing user profile information.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _bioController;
  Set<String> _selectedInterests = {};
  bool _isSaving = false;
  bool _hasChanges = false;
  bool _isLoadingProfile = true;
  String? _loadError;
  int _retryCount = 0;

  // Photo state
  String? _profilePhotoUrl;
  bool _uploadingProfilePhoto = false;
  List<ProfilePhotoModel> _galleryPhotos = [];
  bool _uploadingGalleryPhoto = false;
  String? _userUrl;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _bioController = TextEditingController();

    // Load current profile data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentProfile();
    });
  }

  Future<void> _loadCurrentProfile() async {
    setState(() {
      _isLoadingProfile = true;
      _loadError = null;
    });

    try {
      // Use retry helper for loading profile
      final profileResult = await retryWithBackoff(
        () => ref.read(currentProfileProvider.future),
        config: RetryConfig.api,
        shouldRetry: RetryPredicates.networkOrServerErrors,
        onRetry: (attempt, error, delay) {
          if (mounted) {
            setState(() => _retryCount = attempt);
          }
        },
      );

      final userResult = await retryWithBackoff(
        () => ref.read(currentUserProvider.future),
        config: RetryConfig.quick,
        shouldRetry: RetryPredicates.networkOrServerErrors,
      );

      // Load gallery photos
      final galleryPhotosResult = await retryWithBackoff(
        () => ref.read(userGalleryPhotosProvider.future),
        config: RetryConfig.quick,
        shouldRetry: RetryPredicates.networkOrServerErrors,
      );

      if (!mounted) return;

      final profile = profileResult.dataOr(null);
      final user = userResult.dataOr(null);
      final galleryPhotos = galleryPhotosResult.dataOr(<ProfilePhotoModel>[]);

      setState(() {
        _firstNameController.text = user?.firstName ?? '';
        _lastNameController.text = user?.lastName ?? '';
        _bioController.text = profile?.bio ?? '';
        _selectedInterests = Set.from(profile?.interests ?? []);
        _profilePhotoUrl = user?.profilePhoto;
        _userUrl = user?.url;
        _userId = _extractUserIdFromUrl(user?.url);
        _galleryPhotos = galleryPhotos;
        _isLoadingProfile = false;
        _retryCount = 0;
      });
    } catch (e) {
      if (mounted) {
        final appError = mapError(e);
        setState(() {
          _isLoadingProfile = false;
          _loadError = appError.message;
        });
      }
    }
  }

  String? _extractUserIdFromUrl(String? url) {
    if (url == null) return null;
    final match = RegExp(r'/users/(\d+)/?').firstMatch(url);
    return match?.group(1);
  }

  Future<void> _pickProfilePhoto() async {
    final source = await PhotoPickerSheet.show(context);
    if (source == null) return;

    final service = ref.read(photoUploadServiceProvider);
    final file = await service.pickImage(source);
    if (file == null) return;

    if (_userId == null) {
      showErrorSnackBar(context, 'User not loaded');
      return;
    }

    setState(() => _uploadingProfilePhoto = true);

    try {
      final url = await service.uploadProfilePhoto(
        File(file.path),
        _userId!,
        isMainPhoto: true,
      );

      // Save to backend
      final api = ref.read(apiClientProvider);
      await api.updateUserProfilePhoto(_userUrl!, url);

      setState(() {
        _profilePhotoUrl = url;
        _uploadingProfilePhoto = false;
        _hasChanges = true;
      });

      ref.invalidate(currentUserProvider);
    } catch (e) {
      setState(() => _uploadingProfilePhoto = false);
      if (mounted) {
        ErrorHandler.showError(context, mapError(e), onRetry: _pickProfilePhoto);
      }
    }
  }

  Future<void> _addGalleryPhoto() async {
    if (_galleryPhotos.length >= maxGalleryPhotos) {
      showErrorSnackBar(context, 'Maximum $maxGalleryPhotos photos allowed.');
      return;
    }

    final source = await PhotoPickerSheet.show(context);
    if (source == null) return;

    final service = ref.read(photoUploadServiceProvider);
    final file = await service.pickImage(source);
    if (file == null) return;

    if (_userId == null) {
      showErrorSnackBar(context, 'User not loaded');
      return;
    }

    setState(() => _uploadingGalleryPhoto = true);

    try {
      final result = await service.uploadWithThumbnail(File(file.path), _userId!);

      // Save to backend
      final api = ref.read(apiClientProvider);
      final newPhoto = await api.createProfilePhoto(
        imageUrl: result.imageUrl,
        thumbnailUrl: result.thumbnailUrl,
        order: _galleryPhotos.length,
      );

      setState(() {
        _galleryPhotos = [..._galleryPhotos, newPhoto];
        _uploadingGalleryPhoto = false;
        _hasChanges = true;
      });

      ref.invalidate(userGalleryPhotosProvider);
    } catch (e) {
      setState(() => _uploadingGalleryPhoto = false);
      if (mounted) {
        ErrorHandler.showError(context, mapError(e), onRetry: _addGalleryPhoto);
      }
    }
  }

  Future<void> _deleteGalleryPhoto(ProfilePhotoModel photo) async {
    try {
      final api = ref.read(apiClientProvider);
      final service = ref.read(photoUploadServiceProvider);

      // Delete from backend
      if (photo.url != null) {
        await api.deleteProfilePhoto(photo.url!);
      }

      // Delete from storage
      service.deletePhotoWithThumbnail(photo.imageUrl, photo.thumbnailUrl);

      setState(() {
        _galleryPhotos = _galleryPhotos.where((p) => p.id != photo.id).toList();
        _hasChanges = true;
      });

      ref.invalidate(userGalleryPhotosProvider);
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(
          context,
          mapError(e),
          onRetry: () => _deleteGalleryPhoto(photo),
        );
      }
    }
  }

  Future<void> _handlePhotoReorder(int oldIndex, int newIndex) async {
    // Optimistic local reorder
    final reordered = List<ProfilePhotoModel>.from(_galleryPhotos);
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);
    setState(() {
      _galleryPhotos = reordered;
      _hasChanges = true;
    });

    // Persist to backend
    try {
      final api = ref.read(apiClientProvider);
      final ids = reordered
          .where((p) => p.id != null)
          .map((p) => p.id!)
          .toList();
      await api.reorderProfilePhotos(ids);
      ref.invalidate(userGalleryPhotosProvider);
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          final reverted = List<ProfilePhotoModel>.from(_galleryPhotos);
          final movedItem = reverted.removeAt(newIndex);
          reverted.insert(oldIndex, movedItem);
          _galleryPhotos = reverted;
        });
        showErrorSnackBar(context, 'No se pudo reordenar las fotos');
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final api = ref.read(apiClientProvider);
      final user = await ref.read(currentUserProvider.future);

      // Update all fields via user endpoint (handles profile get_or_create)
      if (user?.url != null) {
        final userResult = await retryWithBackoff(
          () => api.updateUser(user!.url!, {
            'first_name': _firstNameController.text.trim(),
            'last_name': _lastNameController.text.trim(),
            'bio': _bioController.text.trim(),
            'interests': _selectedInterests.toList(),
          }),
          config: RetryConfig.api,
          shouldRetry: RetryPredicates.networkOrServerErrors,
        );

        if (!userResult.success) {
          throw userResult.error ?? Exception('Failed to save user data');
        }
      }

      // Refresh providers
      ref.invalidate(currentProfileProvider);
      ref.invalidate(currentUserProvider);

      if (mounted) {
        showSuccessSnackBar(context, 'Perfil actualizado');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        final appError = mapError(e);
        if (appError is ValidationException) {
          ErrorHandler.showValidationErrors(context, appError);
        } else {
          ErrorHandler.showError(
            context,
            appError,
            onRetry: appError.isRecoverable ? _saveProfile : null,
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _toggleInterest(String interest) {
    setState(() {
      if (_selectedInterests.contains(interest)) {
        _selectedInterests.remove(interest);
      } else {
        _selectedInterests.add(interest);
      }
      _hasChanges = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      appBar: AppBar(
        backgroundColor: colors.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
          onPressed: () => _confirmExit(),
        ),
        title: Text(
          'Edit Profile',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _hasChanges && !_isSaving && !_isLoadingProfile
                ? _saveProfile
                : null,
            child: _isSaving
                ? const InlineLoadingIndicator(size: 16, color: AppColors.accentCoral)
                : Text(
                    'Save',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _hasChanges && !_isLoadingProfile
                          ? AppColors.accentCoral
                          : colors.textPlaceholder,
                    ),
                  ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final colors = AppColors.of(context);

    // Show loading state
    if (_isLoadingProfile) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LoadingIndicator(message: 'Loading your profile...'),
            if (_retryCount > 0) ...[
              const SizedBox(height: 12),
              Text(
                'Retry attempt $_retryCount...',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      );
    }

    // Show error state
    if (_loadError != null) {
      return ErrorState(
        message: 'No se pudo cargar el perfil',
        details: _loadError,
        icon: LucideIcons.userX,
        onRetry: _loadCurrentProfile,
        onBack: () => context.pop(),
      );
    }

    // Show form
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Profile photo section
          Center(
            child: ProfileAvatar(
              imageUrl: _profilePhotoUrl,
              initials: _getInitials(),
              size: 110,
              showEditBadge: true,
              isLoading: _uploadingProfilePhoto,
              onTap: _isSaving ? null : _pickProfilePhoto,
            ),
          ),

          const SizedBox(height: 24),

          // Gallery photos section
          PhotoGallerySection(
            photos: _galleryPhotos,
            onAddPhoto: _isSaving ? () {} : _addGalleryPhoto,
            onDeletePhoto: _deleteGalleryPhoto,
            isLoading: _uploadingGalleryPhoto,
            title: 'Gallery Photos',
            subtitle: '${_galleryPhotos.length}/$maxGalleryPhotos',
            reorderable: true,
            onReorder: _handlePhotoReorder,
          ),

          const SizedBox(height: 32),

          // First name
          _buildTextField(
            label: 'First Name',
            controller: _firstNameController,
            onChanged: (_) => _onFieldChanged(),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'First name is required';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Last name
          _buildTextField(
            label: 'Last Name',
            controller: _lastNameController,
            onChanged: (_) => _onFieldChanged(),
          ),

          const SizedBox(height: 16),

          // Bio
          _buildTextField(
            label: 'Bio',
            controller: _bioController,
            onChanged: (_) => _onFieldChanged(),
            maxLines: 3,
            maxLength: 150,
            hint: 'Tell others a bit about yourself...',
          ),

          const SizedBox(height: 24),

          // Interests section
          Text(
            'Interests',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select at least 3 interests',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: colors.textPlaceholder,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _availableInterests.map((interest) {
              final isSelected = _selectedInterests.contains(interest);
              final emoji = getInterestEmoji(interest);
              return GestureDetector(
                onTap: () => _toggleInterest(interest),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? colors.badgeCoral : colors.bgCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.accentCoral
                          : colors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(
                        interest,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected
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

          const SizedBox(height: 40),

          // Save button
          GestureDetector(
            onTap: _hasChanges && !_isSaving ? _saveProfile : null,
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: _hasChanges && !_isSaving
                    ? const LinearGradient(
                        colors: [AppColors.gradientStart, AppColors.gradientEnd],
                      )
                    : null,
                color: _hasChanges && !_isSaving ? null : colors.bgCard,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Save Changes',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _hasChanges
                              ? Colors.white
                              : colors.textPlaceholder,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required Function(String) onChanged,
    String? hint,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          onChanged: onChanged,
          maxLines: maxLines,
          maxLength: maxLength,
          validator: validator,
          style: GoogleFonts.dmSans(
            fontSize: 15,
            color: colors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.dmSans(
              fontSize: 15,
              color: colors.textPlaceholder,
            ),
            filled: true,
            fillColor: colors.bgCard,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.accentCoral),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.accentCoral),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  String _getInitials() {
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();

    String initials = '';
    if (first.isNotEmpty) initials += first[0].toUpperCase();
    if (last.isNotEmpty) initials += last[0].toUpperCase();

    return initials.isEmpty ? '?' : initials;
  }

  void _confirmExit() {
    if (!_hasChanges) {
      context.pop();
      return;
    }

    final colors = AppColors.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Discard Changes?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'You have unsaved changes. Are you sure you want to leave?',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Keep Editing',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop();
            },
            child: Text(
              'Discard',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
