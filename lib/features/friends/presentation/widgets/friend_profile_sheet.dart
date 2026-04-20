import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/profile_model.dart';
import '../../providers/friends_providers.dart';

/// Interest emoji + color maps for display.
const _interestEmoji = {
  'Gaming': '\u{1f3ae}',
  'Music': '\u{1f3b5}',
  'Coffee': '\u{2615}',
  'Fitness': '\u{1f3c3}',
  'Food': '\u{1f374}',
  'Reading': '\u{1f4da}',
  'Art': '\u{1f3a8}',
  'Movies': '\u{1f3ac}',
  'Tech': '\u{1f4bb}',
  'Outdoors': '\u{1f333}',
  'Sports': '\u{26bd}',
  'Photography': '\u{1f4f7}',
};

const _interestColorKey = {
  'Gaming': 'coral',
  'Music': 'yellow',
  'Coffee': 'indigo',
  'Fitness': 'green',
  'Food': 'green',
  'Reading': 'indigo',
  'Art': 'yellow',
  'Movies': 'coral',
  'Tech': 'indigo',
  'Outdoors': 'green',
  'Sports': 'coral',
  'Photography': 'yellow',
};

Color _badgeColor(String key, AppColorSet colors) {
  switch (key) {
    case 'coral':
      return colors.badgeCoral;
    case 'yellow':
      return colors.badgeYellow;
    case 'green':
      return colors.badgeGreen;
    default:
      return colors.badgeIndigo;
  }
}

Color _badgeTextColor(String key) {
  switch (key) {
    case 'coral':
      return AppColors.accentCoral;
    case 'yellow':
      return AppColors.accentYellow;
    case 'green':
      return AppColors.accentGreen;
    default:
      return AppColors.accentIndigo;
  }
}

/// Shows a profile popup bottom sheet for a friend.
void showFriendProfileSheet(BuildContext context, FriendDisplay friend) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _FriendProfileSheet(friend: friend),
  );
}

class _FriendProfileSheet extends ConsumerWidget {
  const _FriendProfileSheet({required this.friend});

  final FriendDisplay friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final photoUrl = friend.profilePhoto;
    // Fetch the full profile on demand. Falls back to whatever the list
    // already had (name/photo come from the inline user detail).
    final profileAsync = friend.user.url == null
        ? const AsyncValue<ProfileModel?>.data(null)
        : ref.watch(friendProfileProvider(friend.user.url!));
    final profile = profileAsync.valueOrNull ?? friend.profile;
    final interests = profile?.interests ?? friend.interests;
    final bio = profile?.bio ?? friend.bio;
    final age = profile?.age ?? friend.age;
    final gender = profile?.gender ?? friend.gender;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  // Profile photo
                  _buildProfilePhoto(colors, photoUrl),
                  const SizedBox(height: 16),

                  // Name
                  Text(
                    friend.name,
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 4),

                  // Source badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: friend.isSolo
                          ? colors.badgeCoral
                          : colors.badgeIndigo,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          friend.isSolo
                              ? LucideIcons.heartHandshake
                              : LucideIcons.userPlus,
                          size: 12,
                          color: friend.isSolo
                              ? AppColors.accentCoral
                              : AppColors.accentIndigo,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          friend.isSolo ? 'Solo Mode' : 'Directo',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: friend.isSolo
                                ? AppColors.accentCoral
                                : AppColors.accentIndigo,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Details row
                  if (age != null || gender != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (age != null) ...[
                          Icon(LucideIcons.calendar,
                              size: 14, color: colors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            '$age años',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                        if (age != null && gender != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '·',
                              style: GoogleFonts.dmSans(
                                color: colors.textPlaceholder,
                              ),
                            ),
                          ),
                        if (gender != null) ...[
                          Icon(LucideIcons.user,
                              size: 14, color: colors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            _genderLabel(gender),
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],

                  // Bio
                  if (bio != null && bio.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        bio,
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: colors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],

                  // Interests
                  if (interests.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Intereses',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: interests.map((name) {
                        final emoji = _interestEmoji[name] ?? '\u{2728}';
                        final colorKey = _interestColorKey[name] ?? 'indigo';
                        final bgColor = _badgeColor(colorKey, colors);
                        final textColor = _badgeTextColor(colorKey);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$emoji $name',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textColor,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  // Gallery photos placeholder
                  // TODO: fetch profile photos via API if needed

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePhoto(AppColorSet colors, String? photoUrl) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: friend.isSolo ? AppColors.accentCoral : colors.border,
            width: 3,
          ),
        ),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: photoUrl,
            width: 100,
            height: 100,
            fit: BoxFit.cover,
            placeholder: (_, __) => _fallbackPhoto(colors),
            errorWidget: (_, __, ___) => _fallbackPhoto(colors),
          ),
        ),
      );
    }
    return _fallbackPhoto(colors);
  }

  Widget _fallbackPhoto(AppColorSet colors) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: friend.avatarColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          friend.initials,
          style: GoogleFonts.dmSans(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: AppColors.textWhite,
          ),
        ),
      ),
    );
  }

  String _genderLabel(String gender) {
    switch (gender.toLowerCase()) {
      case 'male':
        return 'Hombre';
      case 'female':
        return 'Mujer';
      case 'non_binary':
      case 'nonbinary':
        return 'No binario';
      default:
        return gender;
    }
  }
}
