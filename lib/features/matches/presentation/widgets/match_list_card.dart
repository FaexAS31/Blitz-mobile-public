import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/models/models.dart';
import '../../providers/match_providers.dart';

/// Card displaying a match in the matches list.
class MatchListCard extends StatelessWidget {
  const MatchListCard({
    super.key,
    required this.enrichedMatch,
    required this.onTap,
    this.onChat,
    this.onMore,
  });

  final EnrichedMatch enrichedMatch;
  final VoidCallback onTap;
  final VoidCallback? onChat;
  final void Function(String action)? onMore;

  /// Show nudge for active matches older than 24h that can chat.
  bool get _shouldShowNudge {
    final match = enrichedMatch.match;
    return match.status == MatchStatus.active &&
        match.canChat &&
        match.daysSinceMatch > 0;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final match = enrichedMatch.match;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            // Stacked group avatars
            _buildStackedAvatars(),

            const SizedBox(width: 14),

            // Match info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Group names
                  Text(
                    enrichedMatch.displayName,
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 4),

                  // Match date and member count
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          match.matchedAtDisplay,
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.textPlaceholder,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${enrichedMatch.totalMembers} miembros',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),

                  // Common interests chips
                  if (enrichedMatch.commonInterests.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: enrichedMatch.commonInterests.take(3).map((interest) {
                        final emoji = getInterestEmoji(interest);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.badgeGreen,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$emoji $interest',
                            style: GoogleFonts.dmSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.accentGreen,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Status indicator, chat button, and menu
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: _buildStatusBadge(context, match.status),
                    ),
                    if (onMore != null) ...[
                      const SizedBox(width: 4),
                      _buildMoreMenu(context),
                    ],
                  ],
                ),
                if (onChat != null && match.canChat) ...[
                  const SizedBox(height: 8),
                  _shouldShowNudge
                      ? GestureDetector(
                          onTap: onChat,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E0),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFFB74D).withAlpha(80),
                              ),
                            ),
                            child: Text(
                              '¡Saluda! \uD83D\uDC4B',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFE65100),
                              ),
                            ),
                          ),
                        )
                      : GestureDetector(
                          onTap: onChat,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.gradientStart, AppColors.gradientEnd],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  LucideIcons.messageCircle,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Chat',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ] else ...[
                  const SizedBox(height: 8),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 20,
                    color: colors.textPlaceholder,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreMenu(BuildContext context) {
    final colors = AppColors.of(context);
    return PopupMenuButton<String>(
      onSelected: onMore,
      icon: Icon(
        LucideIcons.moreVertical,
        size: 18,
        color: colors.textPlaceholder,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: colors.bgCard,
      itemBuilder: (context) {
        final itemColors = AppColors.of(context);
        return [
          PopupMenuItem(
            value: 'mute',
            child: Row(
              children: [
                Icon(LucideIcons.bellOff, size: 16, color: itemColors.textSecondary),
                const SizedBox(width: 8),
                Text('Silenciar', style: GoogleFonts.dmSans(fontSize: 13)),
              ],
            ),
          ),
        ];
      },
    );
  }

  Widget _buildStackedAvatars() {
    final matchId = enrichedMatch.match.id;
    final g1Members = enrichedMatch.group1?.members ?? [];
    final g2Members = enrichedMatch.group2?.members ?? [];

    // First member photo from each group
    final g1Photo = g1Members.isNotEmpty ? g1Members.first.user.profilePhoto : null;
    final g1Initials = g1Members.isNotEmpty
        ? g1Members.first.user.initials
        : (enrichedMatch.group1?.groupName.isNotEmpty == true
            ? enrichedMatch.group1!.groupName[0].toUpperCase()
            : '?');

    final g2Photo = g2Members.isNotEmpty ? g2Members.first.user.profilePhoto : null;
    final g2Initials = g2Members.isNotEmpty
        ? g2Members.first.user.initials
        : (enrichedMatch.group2?.groupName.isNotEmpty == true
            ? enrichedMatch.group2!.groupName[0].toUpperCase()
            : '?');

    return Hero(
      tag: matchId != null ? 'match-$matchId' : UniqueKey(),
      child: SizedBox(
        width: 60,
        height: 50,
        child: Stack(
          children: [
            // Group 1 — first member
            Positioned(
              left: 0,
              top: 0,
              child: _MatchMemberCircle(
                photoUrl: g1Photo,
                initials: g1Initials,
                gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                size: 44,
              ),
            ),
            // Group 2 — first member (overlapping)
            Positioned(
              left: 20,
              top: 6,
              child: _MatchMemberCircle(
                photoUrl: g2Photo,
                initials: g2Initials,
                gradientColors: const [Color(0xFF22C55E), Color(0xFF10B981)],
                size: 38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, MatchStatus status) {

    final colors = AppColors.of(context);
    Color bgColor;
    Color textColor;
    String label;

    switch (status) {
      case MatchStatus.pending:
        bgColor = colors.badgeYellow;
        textColor = const Color(0xFFD97706);
        label = 'Pendiente';
        break;
      case MatchStatus.active:
        bgColor = colors.badgeGreen;
        textColor = AppColors.accentGreen;
        label = 'Activo';
        break;
      case MatchStatus.chatting:
        bgColor = colors.badgeIndigo;
        textColor = AppColors.accentIndigo;
        label = 'Chateando';
        break;
      case MatchStatus.met:
        bgColor = colors.badgeGreen;
        textColor = AppColors.accentGreen;
        label = '¡Conocidos!';
        break;
      case MatchStatus.past:
        bgColor = colors.bgCard;
        textColor = colors.textSecondary;
        label = 'Pasado';
        break;
      case MatchStatus.expired:
        bgColor = colors.badgeCoral;
        textColor = AppColors.accentCoral;
        label = 'Expirado';
        break;
      case MatchStatus.cancelled:
        bgColor = colors.bgCard;
        textColor = colors.textPlaceholder;
        label = 'Cancelado';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

/// Circle avatar for match cards showing member photo or initials with gradient.
class _MatchMemberCircle extends StatelessWidget {
  const _MatchMemberCircle({
    required this.photoUrl,
    required this.initials,
    required this.gradientColors,
    required this.size,
  });

  final String? photoUrl;
  final String initials;
  final List<Color> gradientColors;
  final double size;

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
        border: Border.all(color: Colors.white, width: 2),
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
        style: GoogleFonts.bricolageGrotesque(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
