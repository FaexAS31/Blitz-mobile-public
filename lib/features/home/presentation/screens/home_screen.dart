import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../core/providers/tutorial_providers.dart';
import '../../../../shared/widgets/tutorial_overlay.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../chat/providers/chat_providers.dart';
import '../../../friends/providers/friends_providers.dart';
import '../../../matches/providers/match_providers.dart';
import '../widgets/blitz_banner.dart';
import '../widgets/group_card.dart';
import '../widgets/heat_map_button.dart';
import '../widgets/match_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);

    final fbUser = ref.watch(authStateProvider).valueOrNull;
    final groupsAsync = ref.watch(userGroupsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final currentProfile = ref.watch(currentProfileProvider);
    final matchesAsync = ref.watch(enrichedMatchesProvider);

    // Check if profile needs completion (no interests)
    final needsProfileCompletion = currentProfile.maybeWhen(
      data: (profile) => profile == null || profile.interests.isEmpty,
      orElse: () => false,
    );

    final firstName = fbUser?.displayName?.split(' ').first ?? 'there';

    final tutorialCompleted = ref.watch(tutorialCompletedProvider);

    return Scaffold(
      body: Stack(
        children: [
        SafeArea(
        child: RefreshIndicator(
          color: AppColors.accentCoral,
          onRefresh: () async {
            ref.invalidate(userGroupsProvider);
            ref.invalidate(notificationsProvider);
            ref.invalidate(userMatchesProvider);
            ref.invalidate(enrichedMatchesProvider);
            await ref.read(userGroupsProvider.future).catchError((_) => <GroupModel>[]);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              const SizedBox(height: 16),

              // Header with action icons
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.accentCoral,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(LucideIcons.zap,
                        color: AppColors.textWhite, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'SquadUp',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  _HeaderActionIcon(
                    icon: LucideIcons.bell,
                    badgeCount: ref.watch(unreadNotificationCountProvider),
                    onTap: () => context.push('/notifications'),
                    colors: colors,
                  ),
                  const SizedBox(width: 8),
                  _HeaderActionIcon(
                    icon: LucideIcons.messageSquare,
                    badgeCount: ref.watch(totalUnreadMessagesProvider),
                    onTap: () => context.push('/chats'),
                    colors: colors,
                  ),
                  const SizedBox(width: 8),
                  _HeaderActionIcon(
                    icon: LucideIcons.userPlus,
                    badgeCount: ref.watch(enrichedFriendsProvider).whenOrNull(
                      data: (d) => d.requests.length,
                    ) ?? 0,
                    onTap: () => context.push('/friends'),
                    colors: colors,
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Greeting
              Text(
                'Hey $firstName,',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '¿Listo para conocer?',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),

              const SizedBox(height: 20),

              // Profile completion banner (shows only if no interests)
              if (needsProfileCompletion)
                _buildProfileCompletionBanner(context, colors),

              if (needsProfileCompletion) const SizedBox(height: 20),

              // Blitz CTA - navigate to Blitz tab
              BlitzBanner(
                onTap: () => context.go('/blitz'),
              ),

              const SizedBox(height: 24),

              // Quick Actions Row
              Row(
                children: [
                  _QuickActionCard(
                    icon: LucideIcons.users,
                    label: 'Amigos',
                    color: AppColors.accentIndigo,
                    onTap: () => context.push('/friends'),
                    colors: colors,
                  ),
                  const SizedBox(width: 12),
                  _QuickActionCard(
                    icon: LucideIcons.users2,
                    label: 'Grupos',
                    color: AppColors.accentGreen,
                    onTap: () => context.push('/groups'),
                    colors: colors,
                  ),
                  const SizedBox(width: 12),
                  _QuickActionCard(
                    icon: LucideIcons.camera,
                    label: 'Recuerdos',
                    color: AppColors.accentYellow,
                    onTap: () => context.push('/memories'),
                    colors: colors,
                  ),
                ],
              ),

              const SizedBox(height: 36),

              // My Groups header with "Ver todos"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Mis Grupos',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.push('/groups'),
                    child: Text(
                      'Ver todos',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentCoral,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Groups list from backend
              groupsAsync.when(
                loading: () => const GroupsListSkeleton(count: 2),
                error: (error, _) {
                  final appError = mapError(error);
                  return ErrorState(
                    message: ErrorMessages.groupsLoadFailed,
                    details: appError.message,
                    icon: LucideIcons.users,
                    onRetry: appError.isRecoverable
                        ? () => ref.invalidate(userGroupsProvider)
                        : null,
                    compact: true,
                  );
                },
                data: (groups) {
                  if (groups.isEmpty) {
                    return _buildEmptyGroups(context, colors);
                  }
                  return Column(
                    children: groups.map((group) {
                      // Determine role based on leader info
                      final isLeader = currentUser.when(
                        data: (u) =>
                            group.leader != null &&
                            u?.url != null &&
                            group.leader!['url'] == u!.url,
                        loading: () => false,
                        error: (_, _) => false,
                      );

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GestureDetector(
                          onTap: () => context.push('/groups/${group.id}'),
                          child: GroupCard(
                            name: group.name,
                            memberCount: group.memberCount,
                            role: isLeader ? 'Líder' : 'Miembro',
                            groupId: group.id,
                            groupUrl: group.url,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 36),

              // Recent Matches
              _buildRecentMatches(context, ref, matchesAsync, colors),

              const SizedBox(height: 28),

              // Heat Map
              GestureDetector(
                onTap: () => context.push('/heat-map'),
                child: const HeatMapButton(),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
        ),
        // Tutorial overlay
        if (!tutorialCompleted)
          const TutorialOverlay(),
        ],
      ),
    );
  }

  static String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'hace ${diff.inHours}h';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return '${diff.inDays} días';
    return 'hace ${(diff.inDays / 7).floor()}s';
  }

  static const _matchGradients = [
    LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF8E53)]),
    LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]),
    LinearGradient(colors: [Color(0xFF10B981), Color(0xFF34D399)]),
    LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)]),
  ];

  Widget _buildRecentMatches(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<EnrichedMatch>> matchesAsync,
    AppColorSet colors,
  ) {
    return matchesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (matches) {
        final recent = matches.where((m) => m.match.isActive).take(5).toList();
        if (recent.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Matches recientes',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                GestureDetector(
                  onTap: () => context.go('/matches'),
                  child: Text(
                    'Ver todos',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentCoral,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 138,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recent.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final enriched = recent[index];
                  final name = enriched.displayName;
                  final initials = name
                      .split(' ')
                      .where((w) => w.isNotEmpty)
                      .take(2)
                      .map((w) => w[0].toUpperCase())
                      .join();
                  final timeAgo = _relativeTime(enriched.match.matchedAt);
                  final gradient =
                      _matchGradients[index % _matchGradients.length];

                  // Extract first member photo from each group
                  final g1Members = enriched.group1?.members ?? [];
                  final g2Members = enriched.group2?.members ?? [];
                  final g1Photo = g1Members.isNotEmpty
                      ? g1Members.first.user.profilePhoto
                      : null;
                  final g2Photo = g2Members.isNotEmpty
                      ? g2Members.first.user.profilePhoto
                      : null;
                  final g1Initials = g1Members.isNotEmpty
                      ? g1Members.first.user.initials
                      : null;
                  final g2Initials = g2Members.isNotEmpty
                      ? g2Members.first.user.initials
                      : null;

                  return GestureDetector(
                    onTap: () {
                      final matchId = enriched.match.resolvedId;
                      if (matchId != null) {
                        context.push('/matches/$matchId');
                      }
                    },
                    child: SizedBox(
                      width: 100,
                      child: MatchCard(
                        initials: initials,
                        name: name,
                        time: timeAgo,
                        gradient: gradient,
                        matchId: enriched.match.id,
                        group1PhotoUrl: g1Photo,
                        group2PhotoUrl: g2Photo,
                        group1Initials: g1Initials,
                        group2Initials: g2Initials,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyGroups(BuildContext context, AppColorSet colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.badgeCoral.withAlpha(120),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.users,
                color: AppColors.accentCoral, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            'Aún no tienes grupos',
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Crea un grupo o únete con código de invitación',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => context.push('/groups/join'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: colors.bgPage,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.link,
                            color: colors.textSecondary, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Unirse',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => context.push('/groups/create'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.accentCoral,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.plus,
                            color: AppColors.textWhite, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Crear',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textWhite,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildProfileCompletionBanner(
      BuildContext context, AppColorSet colors) {
    return GestureDetector(
      onTap: () => context.push('/profile-setup'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.accentIndigo.withValues(alpha: 0.15),
              AppColors.accentIndigo.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.accentIndigo.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.accentIndigo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                LucideIcons.sparkles,
                size: 22,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Completa tu perfil',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Agrega intereses para mejores matches',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: AppColors.accentIndigo,
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon button with optional badge count for the home header.
class _HeaderActionIcon extends StatelessWidget {
  const _HeaderActionIcon({
    required this.icon,
    required this.badgeCount,
    required this.onTap,
    required this.colors,
  });

  final IconData icon;
  final int badgeCount;
  final VoidCallback onTap;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticService.light();
        onTap();
      },
      child: SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: colors.textSecondary, size: 20),
            ),
            if (badgeCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.accentCoral,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.bgPage, width: 1.5),
                  ),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  child: Center(
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Quick action card for the home screen shortcuts row.
class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    required this.colors,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
