import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.initials,
    required this.name,
    required this.time,
    required this.gradient,
    this.matchId,
    this.group1PhotoUrl,
    this.group2PhotoUrl,
    this.group1Initials,
    this.group2Initials,
  });

  final String initials;
  final String name;
  final String time;
  final LinearGradient gradient;
  final int? matchId;

  /// Profile photo URL for the first member of group 1.
  final String? group1PhotoUrl;

  /// Profile photo URL for the first member of group 2.
  final String? group2PhotoUrl;

  /// Initials for group 1's first member.
  final String? group1Initials;

  /// Initials for group 2's first member.
  final String? group2Initials;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Hero(
            tag: matchId != null ? 'match-$matchId' : UniqueKey(),
            child: SizedBox(
              width: 56,
              height: 44,
              child: Stack(
                children: [
                  // Group 1 member
                  Positioned(
                    left: 0,
                    top: 0,
                    child: _MemberCircle(
                      photoUrl: group1PhotoUrl,
                      initials: group1Initials ?? initials,
                      gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      size: 40,
                      borderColor: colors.bgCard,
                    ),
                  ),
                  // Group 2 member
                  Positioned(
                    left: 20,
                    top: 6,
                    child: _MemberCircle(
                      photoUrl: group2PhotoUrl,
                      initials: group2Initials ?? '?',
                      gradientColors: const [Color(0xFF22C55E), Color(0xFF10B981)],
                      size: 34,
                      borderColor: colors.bgCard,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            time,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: colors.textPlaceholder,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberCircle extends StatelessWidget {
  const _MemberCircle({
    required this.photoUrl,
    required this.initials,
    required this.gradientColors,
    required this.size,
    required this.borderColor,
  });

  final String? photoUrl;
  final String initials;
  final List<Color> gradientColors;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: hasPhoto
            ? null
            : LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: photoUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (_, __) => _buildInitials(),
                errorWidget: (_, __, ___) => _buildInitials(),
              ),
            )
          : _buildInitials(),
    );
  }

  Widget _buildInitials() {
    return Center(
      child: Text(
        initials,
        style: GoogleFonts.dmSans(
          fontSize: size * 0.33,
          fontWeight: FontWeight.w700,
          color: AppColors.textWhite,
        ),
      ),
    );
  }
}
