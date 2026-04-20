import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/member_avatar_stack.dart';

class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.name,
    required this.memberCount,
    required this.role,
    this.groupId,
    this.groupUrl,
  });

  final String name;
  final int memberCount;
  final String role;
  final int? groupId;
  final String? groupUrl;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isLeader = role == 'Líder';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          // Stacked member avatars
          if (groupUrl != null)
            GroupMemberAvatars(
              groupUrl: groupUrl!,
              size: 28,
              overlap: 14,
              maxDisplay: 3,
              memberCount: memberCount,
              borderColor: colors.bgPage,
              heroTag: groupId != null ? 'group-$groupId' : null,
            )
          else
            Hero(
              tag: groupId != null ? 'group-$groupId' : UniqueKey(),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.accentCoral,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.bgPage, width: 2),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 14),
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
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      '$memberCount miembros',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                    if (isLeader) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 2, horizontal: 8),
                        decoration: BoxDecoration(
                          color: colors.badgeYellow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Líder',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ] else
                      Text(
                        '  ·  $role',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: colors.textPlaceholder,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight,
              color: colors.border, size: 18),
        ],
      ),
    );
  }
}
