import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';

class DetailedStatsScreen extends ConsumerWidget {
  const DetailedStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final isPremium = ref.watch(isPremiumProvider);
    final statsAsync = ref.watch(detailedStatsProvider);

    // Premium gate: show upgrade prompt if not premium
    if (!isPremium) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        UpgradePromptSheet.show(context, 'detailed_stats');
        context.pop();
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(LucideIcons.arrowLeft,
                            color: colors.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Estadísticas detalladas',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(LucideIcons.crown,
                        size: 22, color: AppColors.accentIndigo),
                  ],
                ),
              ),
            ),

            // Content
            Expanded(
              child: statsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.accentCoral),
                ),
                error: (_, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.alertCircle,
                          size: 40, color: colors.textPlaceholder),
                      const SizedBox(height: 12),
                      Text(
                        'No se pudieron cargar las estadísticas',
                        style: GoogleFonts.dmSans(
                            color: colors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () =>
                            ref.invalidate(detailedStatsProvider),
                        child: Text(
                          'Reintentar',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentCoral,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                data: (stats) {
                  if (stats == null) {
                    return const Center(
                      child: Text('No disponible'),
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      // Stats grid
                      GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.3,
                        children: [
                          _StatTile(
                            icon: LucideIcons.zap,
                            iconColor: AppColors.accentCoral,
                            label: 'Total Blitz',
                            value: '${stats.totalBlitzes}',
                          ),
                          _StatTile(
                            icon: LucideIcons.heart,
                            iconColor: AppColors.accentIndigo,
                            label: 'Total Swipes',
                            value: '${stats.totalSwipes}',
                          ),
                          _StatTile(
                            icon: LucideIcons.users,
                            iconColor: AppColors.accentGreen,
                            label: 'Total Matches',
                            value: '${stats.totalMatches}',
                          ),
                          _StatTile(
                            icon: LucideIcons.trendingUp,
                            iconColor: AppColors.accentYellow,
                            label: 'Tasa de Match',
                            value:
                                '${(stats.matchRate * 100).toStringAsFixed(1)}%',
                          ),
                          _StatTile(
                            icon: LucideIcons.mapPin,
                            iconColor: AppColors.accentIndigo,
                            label: 'Total Meetups',
                            value: '${stats.totalMeetups}',
                          ),
                          _StatTile(
                            icon: LucideIcons.heartHandshake,
                            iconColor: AppColors.accentCoral,
                            label: 'Solo Connections',
                            value: '${stats.soloConnections}',
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      // Likes / Skips ratio bar
                      Text(
                        'Likes vs Skips',
                        style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _LikesSkipsBar(
                        likes: stats.totalLikes,
                        skips: stats.totalSkips,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LikesSkipsBar extends StatelessWidget {
  const _LikesSkipsBar({required this.likes, required this.skips});

  final int likes;
  final int skips;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final total = likes + skips;
    final likeRatio = total > 0 ? likes / total : 0.5;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          // Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  Flexible(
                    flex: (likeRatio * 100).round().clamp(1, 99),
                    child: Container(color: AppColors.accentGreen),
                  ),
                  Flexible(
                    flex: ((1 - likeRatio) * 100).round().clamp(1, 99),
                    child: Container(color: AppColors.accentCoral),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.accentGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Likes: $likes',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.accentCoral,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Skips: $skips',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
