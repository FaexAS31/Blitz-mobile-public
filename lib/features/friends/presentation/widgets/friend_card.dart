import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

class FriendCard extends StatelessWidget {
  const FriendCard({
    super.key,
    required this.name,
    required this.initials,
    required this.avatarColor,
    this.profilePhoto,
    this.isSolo = false,
    this.onTap,
    this.onMore,
  });

  final String name;
  final String initials;
  final Color avatarColor;
  final String? profilePhoto;
  final bool isSolo;
  final VoidCallback? onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Avatar with profile photo
            _buildAvatar(colors),
            const SizedBox(width: 12),

            // Name + source badge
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        isSolo ? LucideIcons.heartHandshake : LucideIcons.userPlus,
                        size: 12,
                        color: isSolo ? AppColors.accentCoral : colors.textPlaceholder,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isSolo ? 'Solo Mode' : 'Agregado',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: isSolo ? AppColors.accentCoral : colors.textPlaceholder,
                          fontWeight: isSolo ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Chevron + More button
            Icon(
              LucideIcons.chevronRight,
              color: colors.textPlaceholder,
              size: 18,
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onMore,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  LucideIcons.moreVertical,
                  color: colors.textPlaceholder,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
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
          border: Border.all(
            color: isSolo
                ? AppColors.accentCoral.withValues(alpha: 0.3)
                : colors.border,
            width: isSolo ? 2 : 1,
          ),
        ),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: profilePhoto!,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              color: avatarColor,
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
            ),
            errorWidget: (_, __, ___) => Container(
              color: avatarColor,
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
            ),
          ),
        ),
      );
    }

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
