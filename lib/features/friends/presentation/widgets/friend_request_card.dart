import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

class FriendRequestCard extends StatelessWidget {
  const FriendRequestCard({
    super.key,
    required this.name,
    required this.initials,
    required this.avatarColor,
    this.profilePhoto,
    this.onAccept,
    this.onDecline,
  });

  final String name;
  final String initials;
  final Color avatarColor;
  final String? profilePhoto;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Avatar
          _buildAvatar(colors),
          const SizedBox(width: 12),

          // Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Quiere ser tu amigo',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Accept
          GestureDetector(
            onTap: onAccept,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.badgeGreen,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.check,
                color: AppColors.accentGreen,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Decline
          GestureDetector(
            onTap: onDecline,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.badgeCoral,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.x,
                color: AppColors.accentCoral,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(AppColorSet colors) {
    if (profilePhoto != null && profilePhoto!.isNotEmpty) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.border),
        ),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: profilePhoto!,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            placeholder: (_, __) => _fallbackAvatar(),
            errorWidget: (_, __, ___) => _fallbackAvatar(),
          ),
        ),
      );
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: avatarColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textWhite,
          ),
        ),
      ),
    );
  }
}
