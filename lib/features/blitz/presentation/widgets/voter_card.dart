import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';

/// Card displaying a voter's status in the consensus screen.
class VoterCard extends StatelessWidget {
  const VoterCard({
    super.key,
    required this.user,
    required this.vote,
    this.isCurrentUser = false,
  });

  final UserModel user;
  final BlitzVoteModel vote;
  final bool isCurrentUser;

  static const _gradientColors = [
    [Color(0xFFFF6B6B), Color(0xFFFF8E53)], // Coral
    [Color(0xFF22C55E), Color(0xFF10B981)], // Green
    [Color(0xFF6366F1), Color(0xFF8B5CF6)], // Indigo
    [Color(0xFFFCD34D), Color(0xFFF59E0B)], // Yellow
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isApproved = vote.isApproved;
    final isRejected = vote.isRejected;
    final isPending = !vote.hasVoted;

    // Background and border colors based on status
    Color bgColor;
    Color borderColor;
    if (isApproved) {
      bgColor = colors.badgeGreen.withValues(alpha: 0.5);
      borderColor = AppColors.accentGreen.withValues(alpha: 0.4);
    } else if (isRejected) {
      bgColor = colors.badgeCoral.withValues(alpha: 0.5);
      borderColor = AppColors.accentCoral.withValues(alpha: 0.4);
    } else {
      bgColor = colors.badgeYellow;
      borderColor = const Color(0xFFFCD34D).withValues(alpha: 0.6);
    }

    // Avatar gradient
    final colorIndex = (user.id ?? user.fullName.hashCode) % _gradientColors.length;
    final avatarColors = _gradientColors[colorIndex];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: avatarColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                user.initials,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isCurrentUser ? '${user.fullName} (You)' : user.fullName,
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                // Status row
                Row(
                  children: [
                    _buildStatusIcon(isApproved, isRejected, isPending),
                    const SizedBox(width: 4),
                    Text(
                      _getStatusText(isApproved, isRejected, isPending),
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _getStatusColor(isApproved, isRejected, isPending),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIcon(bool approved, bool rejected, bool pending) {
    if (approved) {
      return const Icon(
        LucideIcons.checkCircle,
        size: 14,
        color: AppColors.accentGreen,
      );
    } else if (rejected) {
      return const Icon(
        LucideIcons.xCircle,
        size: 14,
        color: AppColors.accentCoral,
      );
    } else {
      return Icon(
        LucideIcons.timer,
        size: 14,
        color: const Color(0xFFF59E0B), // Orange/amber
      );
    }
  }

  String _getStatusText(bool approved, bool rejected, bool pending) {
    if (approved) return 'Approved';
    if (rejected) return 'Rejected';
    return 'Pending';
  }

  Color _getStatusColor(bool approved, bool rejected, bool pending) {
    if (approved) return AppColors.accentGreen;
    if (rejected) return AppColors.accentCoral;
    return const Color(0xFFF59E0B); // Orange/amber
  }
}
