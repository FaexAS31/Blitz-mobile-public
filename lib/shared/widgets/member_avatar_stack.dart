import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../features/groups/providers/groups_providers.dart';

/// Data for a single member avatar.
class MemberAvatarData {
  final String? photoUrl;
  final String initials;
  final Color fallbackColor;

  const MemberAvatarData({
    this.photoUrl,
    required this.initials,
    required this.fallbackColor,
  });
}

/// Default fallback colors for avatar circles.
const _defaultAvatarColors = [
  AppColors.accentCoral,
  AppColors.accentGreen,
  AppColors.accentIndigo,
  AppColors.accentYellow,
];

/// Stacked circle avatars showing member profile photos or initials.
///
/// Used in group cards, match cards, and anywhere members need visual display.
class MemberAvatarStack extends StatelessWidget {
  const MemberAvatarStack({
    super.key,
    required this.members,
    this.size = 36,
    this.overlap = 16,
    this.maxDisplay = 3,
    this.borderColor,
    this.borderWidth = 2,
  });

  /// Member data (photo URL + initials + color).
  final List<MemberAvatarData> members;

  /// Size of each avatar circle.
  final double size;

  /// How much each circle overlaps the previous one.
  final double overlap;

  /// Maximum number of avatars to display.
  final int maxDisplay;

  /// Border color around each circle (defaults to bgCard).
  final Color? borderColor;

  /// Border width.
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final border = borderColor ?? colors.bgCard;
    final displayCount = members.length.clamp(0, maxDisplay);
    final totalWidth = displayCount > 0
        ? size + (displayCount - 1) * overlap
        : size;

    return SizedBox(
      width: totalWidth,
      height: size,
      child: Stack(
        children: List.generate(displayCount, (i) {
          final member = members[i];
          return Positioned(
            left: i * overlap,
            child: _MemberCircle(
              photoUrl: member.photoUrl,
              initials: member.initials,
              fallbackColor: member.fallbackColor,
              size: size,
              borderColor: border,
              borderWidth: borderWidth,
            ),
          );
        }),
      ),
    );
  }
}

/// A single circular member avatar with photo or initials fallback.
class _MemberCircle extends StatelessWidget {
  const _MemberCircle({
    required this.photoUrl,
    required this.initials,
    required this.fallbackColor,
    required this.size,
    required this.borderColor,
    required this.borderWidth,
  });

  final String? photoUrl;
  final String initials;
  final Color fallbackColor;
  final double size;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    final innerSize = size - borderWidth * 2;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: borderWidth),
        color: hasPhoto ? null : fallbackColor,
      ),
      child: ClipOval(
        child: hasPhoto
            ? CachedNetworkImage(
                imageUrl: photoUrl!,
                width: innerSize,
                height: innerSize,
                fit: BoxFit.cover,
                placeholder: (_, __) => _buildInitials(),
                errorWidget: (_, __, ___) => _buildInitials(),
              )
            : _buildInitials(),
      ),
    );
  }

  Widget _buildInitials() {
    return Container(
      color: fallbackColor,
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.dmSans(
            fontSize: size * 0.33,
            fontWeight: FontWeight.w700,
            color: AppColors.textWhite,
          ),
        ),
      ),
    );
  }
}

/// Consumer widget that auto-fetches group members and displays as stacked avatars.
///
/// Usage: `GroupMemberAvatars(groupUrl: group.url!, size: 28)`
class GroupMemberAvatars extends ConsumerWidget {
  const GroupMemberAvatars({
    super.key,
    required this.groupUrl,
    this.size = 36,
    this.overlap = 16,
    this.maxDisplay = 3,
    this.borderColor,
    this.memberCount = 0,
    this.heroTag,
  });

  final String groupUrl;
  final double size;
  final double overlap;
  final int maxDisplay;
  final Color? borderColor;
  final int memberCount;
  final String? heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(groupMembersProvider(groupUrl));

    return membersAsync.when(
      loading: () => _buildPlaceholder(context),
      error: (_, __) => _buildPlaceholder(context),
      data: (members) {
        final avatarData = members.map((m) {
          final idx = members.indexOf(m);
          return MemberAvatarData(
            photoUrl: m.user.profilePhoto,
            initials: m.user.initials,
            fallbackColor: _defaultAvatarColors[idx % _defaultAvatarColors.length],
          );
        }).toList();

        final stack = MemberAvatarStack(
          members: avatarData,
          size: size,
          overlap: overlap,
          maxDisplay: maxDisplay,
          borderColor: borderColor,
        );

        if (heroTag != null) {
          return Hero(tag: heroTag!, child: stack);
        }
        return stack;
      },
    );
  }

  /// Placeholder with blank colored circles while loading.
  Widget _buildPlaceholder(BuildContext context) {
    final colors = AppColors.of(context);
    final count = memberCount.clamp(1, maxDisplay);
    final totalWidth = size + (count - 1) * overlap;

    return SizedBox(
      width: totalWidth,
      height: size,
      child: Stack(
        children: List.generate(count, (i) {
          return Positioned(
            left: i * overlap,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: colors.border.withAlpha(60),
                shape: BoxShape.circle,
                border: Border.all(
                  color: borderColor ?? colors.bgCard,
                  width: 2,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
