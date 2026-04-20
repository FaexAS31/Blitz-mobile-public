import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/models/models.dart';

/// Full-screen swipe card for Solo Mode user discovery.
class SoloSwipeCard extends StatelessWidget {
  const SoloSwipeCard({
    super.key,
    required this.user,
  });

  final DiscoverableUserModel user;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed profile photo or gradient fallback
          Positioned.fill(child: _buildPhoto()),

          // Bottom gradient overlay
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 320,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.3),
                    Colors.black.withValues(alpha: 0.7),
                    Colors.black.withValues(alpha: 0.85),
                  ],
                  stops: const [0.0, 0.3, 0.6, 1.0],
                ),
              ),
            ),
          ),

          // Bottom info panel with glassmorphism
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Name + Age
                      Text(
                        user.displayNameWithAge,
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Bio
                      if (user.bio.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          user.bio,
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.85),
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      const SizedBox(height: 12),

                      // Gallery thumbnails strip
                      if (user.profilePhotos.isNotEmpty) ...[
                        SizedBox(
                          height: 60,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: user.profilePhotos.length.clamp(0, 6),
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: user.profilePhotos[index],
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  placeholder: (_, _) => Container(
                                    width: 60,
                                    height: 60,
                                    color:
                                        Colors.white.withValues(alpha: 0.1),
                                  ),
                                  errorWidget: (_, _, _) => Container(
                                    width: 60,
                                    height: 60,
                                    color:
                                        Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Interest chips (common interests highlighted)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: user.interests.take(6).map((interest) {
                          final emoji = getInterestEmoji(interest);
                          final isCommon =
                              user.commonInterests.contains(interest);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isCommon
                                  ? AppColors.accentCoral
                                      .withValues(alpha: 0.25)
                                  : Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: isCommon
                                  ? Border.all(
                                      color: AppColors.accentCoral
                                          .withValues(alpha: 0.5),
                                    )
                                  : null,
                            ),
                            child: Text(
                              '$emoji $interest',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: isCommon
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      // Common interests badge
                      if (user.commonInterests.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentGreen.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.accentGreen.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.sparkles,
                                size: 14,
                                color: AppColors.accentGreen,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${user.commonInterests.length} ${user.commonInterests.length > 1 ? 'intereses en común' : 'interés en común'}',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoto() {
    if (user.profilePhoto != null && user.profilePhoto!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: user.profilePhoto!,
        fit: BoxFit.cover,
        placeholder: (_, _) => _buildFallbackGradient(),
        errorWidget: (_, _, _) => _buildFallbackGradient(),
      );
    }
    return _buildFallbackGradient();
  }

  Widget _buildFallbackGradient() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          user.firstName.isNotEmpty
              ? user.firstName[0].toUpperCase()
              : '?',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 80,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
