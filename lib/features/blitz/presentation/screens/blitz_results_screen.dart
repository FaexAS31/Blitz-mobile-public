import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../chat/providers/chat_providers.dart';
import '../../../matches/providers/match_providers.dart';

/// Screen shown after a Blitz session ends (timer expires or cancelled).
/// Displays session matches with CTAs to view matches or start a new Blitz.
/// Mirrors web BlitzPage 'results' phase.
class BlitzResultsScreen extends ConsumerWidget {
  const BlitzResultsScreen({super.key, required this.onNewBlitz});

  /// Callback to return to BlitzStartScreen for a new session.
  final VoidCallback onNewBlitz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final matchesAsync = ref.watch(enrichedMatchesProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // Header
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(LucideIcons.zap,
                      color: Colors.white, size: 32),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'Blitz Finalizado',
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Aquí están tus resultados de esta sesión',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: colors.textSecondary,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Session matches section
              Text(
                'Matches de esta sesión',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: matchesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.accentCoral),
                  ),
                  error: (_, _) => _buildEmptyMatches(colors),
                  data: (matches) {
                    // Show recent active matches (from current session)
                    final recent = matches
                        .where((m) => m.match.isActive)
                        .take(10)
                        .toList();

                    if (recent.isEmpty) {
                      return _buildEmptyMatches(colors);
                    }

                    return ListView.builder(
                      itemCount: recent.length,
                      itemBuilder: (context, index) {
                        final enriched = recent[index];
                        return _SessionMatchCard(
                          enrichedMatch: enriched,
                          colors: colors,
                          onViewDetail: () {
                            final matchId = enriched.match.resolvedId;
                            if (matchId != null) {
                              context.push('/matches/$matchId');
                            }
                          },
                          onChat: () =>
                              _openChat(context, ref, enriched),
                        );
                      },
                    );
                  },
                ),
              ),

              // CTAs
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.go('/matches'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        child: Center(
                          child: Text(
                            'Ver Matches',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: onNewBlitz,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.gradientStart,
                              AppColors.gradientEnd,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            'Nuevo Blitz',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _openChat(
      BuildContext context, WidgetRef ref, EnrichedMatch enriched) async {
    final match = enriched.match;
    if (match.chat != null) {
      final chatId = Uri.parse(match.chat!)
          .pathSegments
          .where((s) => s.isNotEmpty)
          .last;
      context.push(
          '/chat/$chatId?title=${Uri.encodeComponent(enriched.displayName)}');
    } else {
      final chat = await ref
          .read(chatNotifierProvider.notifier)
          .getOrCreateChat(match.url!);
      if (chat != null && chat.id != null && context.mounted) {
        context.push(
            '/chat/${chat.id}?title=${Uri.encodeComponent(enriched.displayName)}');
      }
    }
  }

  Widget _buildEmptyMatches(AppColorSet colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.bgCard,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.heartOff,
                size: 40, color: colors.textPlaceholder),
          ),
          const SizedBox(height: 16),
          Text(
            'Sin matches esta sesión',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '¡Inténtalo de nuevo con otro grupo!',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionMatchCard extends StatelessWidget {
  const _SessionMatchCard({
    required this.enrichedMatch,
    required this.colors,
    required this.onViewDetail,
    required this.onChat,
  });

  final EnrichedMatch enrichedMatch;
  final AppColorSet colors;
  final VoidCallback onViewDetail;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final name = enrichedMatch.displayName;
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gradientStart, AppColors.gradientEnd],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                initials,
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Name + members
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${enrichedMatch.totalMembers} miembros',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Actions
          GestureDetector(
            onTap: onChat,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.accentIndigo.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(LucideIcons.messageSquare,
                  color: AppColors.accentIndigo, size: 18),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onViewDetail,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.accentCoral.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(LucideIcons.arrowRight,
                  color: AppColors.accentCoral, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
