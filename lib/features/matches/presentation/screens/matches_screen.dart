import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../chat/providers/chat_providers.dart';
import '../../../solo/providers/solo_providers.dart';
import '../../providers/match_providers.dart';
import '../widgets/match_list_card.dart';

/// Screen showing all user's matches split into Grupo (Blitz) and Solo tabs.
class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                'Matches',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),

            // Tab bar — Grupo / Solo
            _buildTabBar(),

            const SizedBox(height: 16),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildGroupTab(),
                  _buildSoloTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final colors = AppColors.of(context);
    final enrichedMatchesAsync = ref.watch(enrichedMatchesProvider);
    final soloMatchesAsync = ref.watch(enrichedSoloMatchesProvider);

    final groupCount = enrichedMatchesAsync.whenData((matches) => matches.length).valueOrNull ?? 0;
    final soloCount = soloMatchesAsync.whenData((matches) => matches.length).valueOrNull ?? 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        labelColor: Colors.white,
        unselectedLabelColor: colors.textSecondary,
        labelStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        dividerColor: Colors.transparent,
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.users, size: 16),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    groupCount > 0 ? 'Grupo ($groupCount)' : 'Grupo',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.heartHandshake, size: 16),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    soloCount > 0 ? 'Solo ($soloCount)' : 'Solo',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  //  GROUP TAB
  // ──────────────────────────────────────────────────────────

  Widget _buildGroupTab() {
    final enrichedMatchesAsync = ref.watch(enrichedMatchesProvider);

    return enrichedMatchesAsync.when(
      loading: () => const MatchesListSkeleton(count: 3),
      error: (error, _) => _buildError(error),
      data: (matches) {
        if (matches.isEmpty) {
          return _buildEmptyState(
            icon: LucideIcons.users,
            title: 'Sin matches grupales',
            subtitle: '¡Empieza un Blitz con tu grupo para hacer match con otros!',
            actionLabel: 'Iniciar Blitz',
            onAction: () => context.go('/blitz'),
          );
        }

        // Separate active vs pending
        final activeMatches = matches.where((m) =>
            m.match.status == MatchStatus.active ||
            m.match.status == MatchStatus.chatting ||
            m.match.status == MatchStatus.met).toList();
        final pendingMatches = matches.where((m) =>
            m.match.status == MatchStatus.pending).toList();
        final pastMatches = matches.where((m) =>
            m.match.status == MatchStatus.past ||
            m.match.status == MatchStatus.expired ||
            m.match.status == MatchStatus.cancelled).toList();

        return RefreshIndicator(
          color: AppColors.accentCoral,
          onRefresh: () async {
            ref.invalidate(userMatchesProvider);
            ref.invalidate(enrichedMatchesProvider);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              if (activeMatches.isNotEmpty) ...[
                _buildSectionHeader(
                  'Activos',
                  activeMatches.length,
                  AppColors.accentGreen,
                ),
                const SizedBox(height: 8),
                ...activeMatches.map((m) => _buildGroupMatchCard(m)),
              ],
              if (pendingMatches.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildSectionHeader(
                  'Pendientes',
                  pendingMatches.length,
                  AppColors.accentYellow,
                ),
                const SizedBox(height: 8),
                ...pendingMatches.map((m) => _buildGroupMatchCard(m)),
              ],
              if (pastMatches.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildSectionHeader(
                  'Pasados',
                  pastMatches.length,
                  AppColors.accentIndigo,
                ),
                const SizedBox(height: 8),
                ...pastMatches.map((m) => _buildGroupMatchCard(m)),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildGroupMatchCard(EnrichedMatch enrichedMatch) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MatchListCard(
        enrichedMatch: enrichedMatch,
        onTap: () {
          final matchId = enrichedMatch.match.resolvedId;
          if (matchId != null) {
            context.push('/matches/$matchId');
          } else {
            _showMatchDataError();
          }
        },
        onChat: enrichedMatch.match.canChat
            ? () => _openChat(enrichedMatch)
            : null,
        onMore: (action) => _handleCardAction(action, enrichedMatch),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  //  SOLO TAB
  // ──────────────────────────────────────────────────────────

  Widget _buildSoloTab() {
    final soloMatchesAsync = ref.watch(enrichedSoloMatchesProvider);

    return soloMatchesAsync.when(
      loading: () => const MatchesListSkeleton(count: 3),
      error: (error, _) => _buildError(error),
      data: (soloMatches) {
        if (soloMatches.isEmpty) {
          return _buildEmptyState(
            icon: LucideIcons.heartHandshake,
            title: 'Sin conexiones solo',
            subtitle: 'Cuando conectes con alguien en Solo Mode, tus matches aparecerán aquí.',
            actionLabel: 'Iniciar Solo Mode',
            onAction: () => context.go('/blitz'),
          );
        }

        return RefreshIndicator(
          color: AppColors.accentCoral,
          onRefresh: () async {
            ref.invalidate(enrichedSoloMatchesProvider);
          },
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: soloMatches.length,
            itemBuilder: (context, index) {
              return _buildSoloMatchCard(soloMatches[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildSoloMatchCard(EnrichedSoloMatch enriched) {
    final colors = AppColors.of(context);
    final initials = enriched.partnerInitials;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          // Avatar with initials
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accentCoral, AppColors.accentYellow],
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
          // Name + status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  enriched.partnerName,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                _buildSoloStatusBadge(enriched.match.status, colors),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Action buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (enriched.partnerId != null)
                GestureDetector(
                  onTap: () => context.push('/user/${enriched.partnerId}'),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.accentIndigo.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(LucideIcons.user,
                        color: AppColors.accentIndigo, size: 18),
                  ),
                ),
              if (enriched.partnerId != null && enriched.match.id != null)
                const SizedBox(width: 8),
              if (enriched.match.id != null)
                GestureDetector(
                  onTap: () =>
                      context.push('/solo/coordination/${enriched.match.id}'),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.accentCoral.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(LucideIcons.compass,
                        color: AppColors.accentCoral, size: 18),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSoloStatusBadge(SoloMatchStatus status, AppColorSet colors) {
    final label = switch (status) {
      SoloMatchStatus.coordinating => 'Coordinando',
      SoloMatchStatus.ready => 'Listo para iniciar',
      SoloMatchStatus.started => 'Iniciado',
      _ => 'Conexión mutua',
    };
    final badgeColor = switch (status) {
      SoloMatchStatus.coordinating => AppColors.accentYellow,
      SoloMatchStatus.ready => AppColors.accentIndigo,
      SoloMatchStatus.started => AppColors.accentGreen,
      _ => AppColors.accentGreen,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: badgeColor,
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  //  SHARED HELPERS
  // ──────────────────────────────────────────────────────────

  Widget _buildSectionHeader(String title, int count, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$title ($count)',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openChat(EnrichedMatch enrichedMatch) async {
    final match = enrichedMatch.match;
    if (match.chat != null) {
      final chatId = Uri.parse(match.chat!).pathSegments.where((s) => s.isNotEmpty).last;
      context.push('/chat/$chatId?title=${Uri.encodeComponent(enrichedMatch.displayName)}');
    } else {
      final chat = await ref.read(chatNotifierProvider.notifier).getOrCreateChat(match.url!);
      if (chat != null && chat.id != null && mounted) {
        context.push('/chat/${chat.id}?title=${Uri.encodeComponent(enrichedMatch.displayName)}');
      }
    }
  }

  void _handleCardAction(String action, EnrichedMatch enrichedMatch) {
    switch (action) {
      case 'mute':
        _toggleMute(enrichedMatch);
        break;
    }
  }

  void _showMatchDataError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Datos del match incompletos — desliza hacia abajo para actualizar',
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
        backgroundColor: AppColors.accentCoral,
        action: SnackBarAction(
          label: 'Actualizar',
          textColor: Colors.white,
          onPressed: () {
            ref.invalidate(userMatchesProvider);
            ref.invalidate(enrichedMatchesProvider);
          },
        ),
      ),
    );
  }

  Future<void> _toggleMute(EnrichedMatch enrichedMatch) async {
    final matchId = enrichedMatch.match.resolvedId;
    if (matchId == null) {
      _showMatchDataError();
      return;
    }

    final api = ref.read(apiClientProvider);
    final isMuted = enrichedMatch.match.isMuted;

    try {
      if (isMuted) {
        await api.unmuteMatch(matchId);
      } else {
        await api.muteMatch(matchId);
      }
      ref.invalidate(userMatchesProvider);
      ref.invalidate(enrichedMatchesProvider);
      if (mounted) {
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
      if (mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    }
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final colors = AppColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.bgCard,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: colors.textPlaceholder,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              GestureDetector(
                onTap: onAction,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    actionLabel,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError(Object error) {
    final appError = mapError(error);
    return ErrorState(
      message: ErrorMessages.matchesLoadFailed,
      details: appError.message,
      icon: LucideIcons.heart,
      onRetry: appError.isRecoverable
          ? () {
              ref.invalidate(userMatchesProvider);
              ref.invalidate(enrichedMatchesProvider);
              ref.invalidate(enrichedSoloMatchesProvider);
            }
          : null,
    );
  }
}
