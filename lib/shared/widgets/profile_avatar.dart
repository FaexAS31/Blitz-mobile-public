import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';

/// Profile avatar widget that displays either a photo or initials with gradient.
///
/// Matches the Pencil design: 110x110px circular avatar with optional edit badge.
/// Shows cached network image if [imageUrl] is provided, otherwise shows [initials]
/// with a coral-to-orange gradient background.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    this.imageUrl,
    required this.initials,
    this.size = 110,
    this.showEditBadge = false,
    this.onTap,
    this.onEditTap,
    this.isLoading = false,
  });

  /// URL of the profile photo (from Firebase Storage).
  final String? imageUrl;

  /// Initials to display when no photo is available (e.g., "FM").
  final String initials;

  /// Size of the avatar (default 110px as per Pencil design).
  final double size;

  /// Whether to show the edit badge overlay.
  final bool showEditBadge;

  /// Callback when the avatar is tapped.
  final VoidCallback? onTap;

  /// Callback when the edit badge is tapped.
  final VoidCallback? onEditTap;

  /// Whether to show a loading indicator.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = imageUrl != null && imageUrl!.isNotEmpty;
    final badgeSize = size * 0.29; // ~32px for 110px avatar
    final badgeOffset = size * 0.71; // Position at bottom-right

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            // Avatar
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: hasPhoto ? null : AppColors.primaryGradient,
              ),
              clipBehavior: Clip.antiAlias,
              child: isLoading
                  ? _buildLoadingState()
                  : hasPhoto
                      ? _buildPhoto()
                      : _buildInitials(),
            ),
            // Edit badge
            if (showEditBadge)
              Positioned(
                left: badgeOffset,
                top: badgeOffset,
                child: GestureDetector(
                  onTap: onEditTap ?? onTap,
                  child: Container(
                    width: badgeSize,
                    height: badgeSize,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A1A1A), Color(0xFF333333)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(badgeSize / 2),
                    ),
                    child: Icon(
                      LucideIcons.pencil,
                      color: AppColors.textWhite,
                      size: badgeSize * 0.44, // ~14px for 32px badge
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoto() {
    return CachedNetworkImage(
      imageUrl: imageUrl!,
      fit: BoxFit.cover,
      width: size,
      height: size,
      placeholder: (_, _) => _buildLoadingState(),
      errorWidget: (_, _, _) => _buildInitials(),
    );
  }

  Widget _buildInitials() {
    return Center(
      child: Text(
        initials.toUpperCase(),
        style: GoogleFonts.dmSans(
          fontSize: size * 0.33, // ~36px for 110px avatar
          fontWeight: FontWeight.w700,
          color: AppColors.textWhite,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
      ),
      child: Center(
        child: SizedBox(
          width: size * 0.27,
          height: size * 0.27,
          child: CircularProgressIndicator(
            color: AppColors.textWhite.withValues(alpha: 0.8),
            strokeWidth: 2,
          ),
        ),
      ),
    );
  }
}
