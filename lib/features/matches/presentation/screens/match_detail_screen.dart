import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/widgets/async_button.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/report_sheet.dart';
import '../../providers/match_providers.dart';
import '../../providers/meetup_plan_providers.dart';
import '../widgets/meetup_plans_section.dart';

/// Detail screen for a single match.
class MatchDetailScreen extends ConsumerWidget {
  const MatchDetailScreen({
    super.key,
    required this.matchId,
  });

  final int matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final enrichedMatchAsync = ref.watch(enrichedMatchDetailProvider(matchId));
    final activitiesAsync = ref.watch(
      matchActivitiesProvider('${ApiConstants.baseUrl}/matches/$matchId/'),
    );

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: enrichedMatchAsync.when(
        loading: () => const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: _MatchDetailSkeleton(),
          ),
        ),
        error: (error, _) => _buildError(context, ref, error),
        data: (enrichedMatch) {
          if (enrichedMatch == null) {
            return _buildError(context, ref, NotFoundException());
          }
          return _buildContent(
            context,
            ref,
            enrichedMatch,
            activitiesAsync.valueOrNull ?? [],
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    EnrichedMatch enrichedMatch,
    List<MatchActivityModel> activities,
  ) {
    final colors = AppColors.of(context);
    final match = enrichedMatch.match;

    return RefreshIndicator(
      color: AppColors.accentCoral,
      onRefresh: () async {
        ref.invalidate(enrichedMatchDetailProvider(matchId));
        ref.invalidate(matchActivitiesProvider('${ApiConstants.baseUrl}/matches/$matchId/'));
        ref.invalidate(meetupPlansForMatchProvider(matchId));
        await ref.read(enrichedMatchDetailProvider(matchId).future);
      },
      child: CustomScrollView(
      slivers: [
        // App bar
        SliverAppBar(
          backgroundColor: colors.bgPage,
          elevation: 0,
          pinned: true,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
            onPressed: () => context.pop(),
          ),
          centerTitle: true,
          title: Text(
            enrichedMatch.displayName,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              icon: const Icon(LucideIcons.flag, color: AppColors.accentCoral, size: 20),
              onPressed: () => ReportSheet.show(
                context,
                ref: ref,
                reportType: ReportType.match,
                targetId: matchId,
              ),
            ),
          ],
        ),

        // Content
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with groups
                _buildHeader(context, enrichedMatch),

                const SizedBox(height: 24),

                // Match stats
                _buildStatsRow(context, enrichedMatch),

                const SizedBox(height: 24),

                // Common interests
                if (enrichedMatch.commonInterests.isNotEmpty) ...[
                  _buildCommonInterests(context, enrichedMatch.commonInterests),
                  const SizedBox(height: 24),
                ],

                // Groups in this Match
                Text(
                  'Grupos en este match',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildGroupCard(
                        context,
                        'Tu grupo',
                        enrichedMatch.group1,
                        AppColors.accentCoral,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildGroupCard(
                        context,
                        'Match',
                        enrichedMatch.group2,
                        AppColors.accentGreen,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Action buttons
                _buildActionButtons(context, ref, match, enrichedMatch),

                const SizedBox(height: 24),

                // Meetup Plans
                MeetupPlansSection(matchId: matchId),

                const SizedBox(height: 24),

                // Timeline
                if (activities.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Actividad',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        'Toda la actividad',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...activities.map((activity) => _buildActivityItem(context, activity)),
                ],

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
    ),
    );
  }

  Widget _buildHeader(BuildContext context, EnrichedMatch enrichedMatch) {
    final colors = AppColors.of(context);
    return Center(
      child: Column(
        children: [
          // Stacked avatars
          Hero(
            tag: 'match-$matchId',
            child: SizedBox(
              width: 140,
              height: 80,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    child: _buildAvatar(
                      enrichedMatch.group1?.groupName ?? 'Grupo 1',
                      const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      60,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    child: _buildAvatar(
                      enrichedMatch.group2?.groupName ?? 'Grupo 2',
                      const [Color(0xFF22C55E), Color(0xFF10B981)],
                      60,
                    ),
                  ),
                  // Heart in center
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.gradientStart, AppColors.gradientEnd],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(
                      LucideIcons.heart,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Match title
          Text(
            enrichedMatch.displayName,
            textAlign: TextAlign.center,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),

          const SizedBox(height: 4),

          // Match date
          Text(
            enrichedMatch.match.matchedAtDisplay,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String name, List<Color> avatarGradient, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: avatarGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, EnrichedMatch enrichedMatch) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            LucideIcons.users,
            '${enrichedMatch.totalMembers}',
            'Miembros',
            AppColors.accentIndigo,
            colors.badgeIndigo,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            LucideIcons.calendar,
            '${enrichedMatch.match.daysSinceMatch}',
            'Días juntos',
            AppColors.accentGreen,
            colors.badgeGreen,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            LucideIcons.sparkles,
            '${enrichedMatch.commonInterests.length}',
            'En común',
            AppColors.accentCoral,
            colors.badgeCoral,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    IconData icon,
    String value,
    String label,
    Color accentColor,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: accentColor),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 10,
              color: accentColor.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommonInterests(BuildContext context, List<String> interests) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Intereses en común',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: interests.map((interest) {
            final emoji = getInterestEmoji(interest);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.badgeGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$emoji $interest',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.accentGreen,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildGroupCard(BuildContext context, String label, enrichedBlitz, Color accentColor) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          // Label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Group name
          Text(
            enrichedBlitz?.groupName ?? 'Desconocido',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          // Members
          Text(
            '${enrichedBlitz?.memberCount ?? 0} miembros',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: colors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, WidgetRef ref, MatchModel match, EnrichedMatch enrichedMatch) {
    final colors = AppColors.of(context);
    return Column(
      children: [
        // Primary: Open Chat
        if (match.canChat && match.id != null)
          AsyncButton(
            text: 'Abrir chat',
            icon: LucideIcons.messageCircle,
            onPressed: () async {
              final matchUrl = '${ApiConstants.baseUrl}/matches/${match.id}/';
              final chat = await ref.read(apiClientProvider).getOrCreateChatForMatch(matchUrl);
              if (context.mounted) context.push('/chat/${chat.id}');
            },
          ),

        const SizedBox(height: 12),

        // Plan Meetup
        GestureDetector(
          onTap: () {
            context.push('/matches/${match.id}/plan-meetup');
          },
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: colors.badgeGreen,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.accentGreen.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.calendar,
                    size: 18,
                    color: AppColors.accentGreen,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Planear encuentro',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Mute toggle
        GestureDetector(
          onTap: () => _toggleMute(context, ref, match),
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    match.isMuted ? LucideIcons.volume2 : LucideIcons.volumeX,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    match.isMuted ? 'Reactivar notificaciones' : 'Silenciar',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityItem(BuildContext context, MatchActivityModel activity) {
    final colors = AppColors.of(context);
    IconData icon;
    Color iconColor;

    switch (activity.activityType) {
      case MatchActivityType.matchCreated:
        icon = LucideIcons.heart;
        iconColor = AppColors.accentCoral;
        break;
      case MatchActivityType.chatStarted:
        icon = LucideIcons.messageCircle;
        iconColor = AppColors.accentIndigo;
        break;
      case MatchActivityType.planSuggested:
      case MatchActivityType.planAccepted:
        icon = LucideIcons.calendar;
        iconColor = AppColors.accentGreen;
        break;
      case MatchActivityType.meetupConfirmed:
      case MatchActivityType.meetupCompleted:
        icon = LucideIcons.mapPin;
        iconColor = AppColors.accentGreen;
        break;
      case MatchActivityType.memoryAdded:
        icon = LucideIcons.star;
        iconColor = AppColors.accentYellow;
        break;
      case MatchActivityType.photoShared:
        icon = LucideIcons.camera;
        iconColor = AppColors.accentIndigo;
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.description.isNotEmpty
                      ? activity.description
                      : _getActivityDescription(activity.activityType),
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  activity.timeAgo,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getActivityDescription(MatchActivityType type) {
    switch (type) {
      case MatchActivityType.matchCreated:
        return '¡Match creado!';
      case MatchActivityType.chatStarted:
        return 'Chat iniciado';
      case MatchActivityType.planSuggested:
        return 'Plan de encuentro sugerido';
      case MatchActivityType.planAccepted:
        return 'Plan de encuentro aceptado';
      case MatchActivityType.meetupConfirmed:
        return 'Encuentro confirmado';
      case MatchActivityType.meetupCompleted:
        return '¡Encuentro completado!';
      case MatchActivityType.memoryAdded:
        return 'Recuerdo agregado';
      case MatchActivityType.photoShared:
        return 'Foto compartida';
    }
  }

  Future<void> _toggleMute(BuildContext context, WidgetRef ref, MatchModel match) async {
    final api = ref.read(apiClientProvider);
    final isMuted = match.isMuted;

    try {
      if (isMuted) {
        await api.unmuteMatch(matchId);
      } else {
        await api.muteMatch(matchId);
      }
      ref.invalidate(enrichedMatchDetailProvider(matchId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isMuted ? 'Match reactivado' : 'Match silenciado',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentIndigo,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    }
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    final appError = mapError(error);
    return SafeArea(
      child: ErrorState(
        message: ErrorMessages.matchesLoadFailed,
        details: appError.message,
        icon: LucideIcons.heart,
        onRetry: appError.isRecoverable
            ? () => ref.invalidate(enrichedMatchDetailProvider(matchId))
            : null,
        onBack: () => context.pop(),
      ),
    );
  }
}

/// Skeleton loading state for match detail screen.
class _MatchDetailSkeleton extends StatelessWidget {
  const _MatchDetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header avatars
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const ShimmerCircle(size: 60),
            Transform.translate(
              offset: const Offset(-20, 0),
              child: const ShimmerCircle(size: 60),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const ShimmerBox(width: 180, height: 24, borderRadius: 8),
        const SizedBox(height: 8),
        const ShimmerBox(width: 120, height: 14, borderRadius: 6),

        const SizedBox(height: 24),

        // Stats row
        Row(
          children: const [
            Expanded(child: ShimmerBox(height: 80, borderRadius: 14)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 80, borderRadius: 14)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 80, borderRadius: 14)),
          ],
        ),

        const SizedBox(height: 24),

        // Interests
        const Align(
          alignment: Alignment.centerLeft,
          child: ShimmerBox(width: 130, height: 14, borderRadius: 6),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            4,
            (_) => const ShimmerBox(width: 80, height: 36, borderRadius: 12),
          ),
        ),

        const SizedBox(height: 24),

        // Group cards
        const ShimmerBox(height: 100, borderRadius: 16),
        const SizedBox(height: 16),
        const ShimmerBox(height: 100, borderRadius: 16),

        const SizedBox(height: 24),

        // Action buttons
        const ShimmerBox(height: 52, borderRadius: 14),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(child: ShimmerBox(height: 48, borderRadius: 14)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 48, borderRadius: 14)),
          ],
        ),
      ],
    );
  }
}
