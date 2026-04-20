import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/member_avatar_stack.dart';
import '../../../../shared/models/models.dart';
import '../../providers/blitz_providers.dart';
import '../widgets/blitz_timer_widget.dart';
import '../widgets/voter_card.dart';

/// Screen for group consensus voting on a like decision.
class GroupConsensusScreen extends ConsumerStatefulWidget {
  const GroupConsensusScreen({
    super.key,
    required this.interactionId,
  });

  final int interactionId;

  @override
  ConsumerState<GroupConsensusScreen> createState() => _GroupConsensusScreenState();
}

class _GroupConsensusScreenState extends ConsumerState<GroupConsensusScreen> {
  bool _isVoting = false;
  Timer? _pollTimer;
  bool _consensusResolved = false;

  // Cache the target-blitz Future so it runs ONCE per target URL. Calling
  // `_fetchTargetBlitz(url)` directly in `FutureBuilder.future` created a
  // new Future on every rebuild, which combined with the 2 s poll produced
  // an infinite `GET /blitzes/{id}/` + `GET /groups/{id}/` loop.
  String? _cachedTargetBlitzUrl;
  Future<EnrichedBlitz?>? _cachedTargetBlitzFuture;

  String get _interactionUrl =>
      '${ApiConstants.baseUrl}/blitzinteractions/${widget.interactionId}/';

  Future<EnrichedBlitz?> _targetBlitzFuture(String blitzUrl) {
    if (_cachedTargetBlitzUrl == blitzUrl && _cachedTargetBlitzFuture != null) {
      return _cachedTargetBlitzFuture!;
    }
    _cachedTargetBlitzUrl = blitzUrl;
    _cachedTargetBlitzFuture = _fetchTargetBlitz(blitzUrl);
    return _cachedTargetBlitzFuture!;
  }

  @override
  void initState() {
    super.initState();
    // Poll votes every 2 seconds so members see each other's votes in real-time
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!_consensusResolved && mounted) {
        ref.invalidate(interactionVotesProvider(_interactionUrl));
        ref.invalidate(blitzInteractionProvider(_interactionUrl));
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeBlitzAsync = ref.watch(activeBlitzProvider);

    return activeBlitzAsync.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.accentCoral),
        ),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: AppColors.of(context).bgPage,
        body: SafeArea(child: _buildError('No se pudo cargar la sesión')),
      ),
      data: (activeBlitz) {
        if (activeBlitz == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go('/home');
          });
          return const SizedBox();
        }
        return _buildContent(activeBlitz);
      },
    );
  }

  Widget _buildContent(BlitzModel activeBlitz) {
    final colors = AppColors.of(context);

    final votesAsync = ref.watch(interactionVotesProvider(_interactionUrl));
    final interactionAsync = ref.watch(blitzInteractionProvider(_interactionUrl));
    final currentUserAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: Column(
        children: [
          // Status bar area + back button
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: Icon(LucideIcons.arrowLeft,
                      color: colors.textPrimary),
                  onPressed: () => context.pop(),
                ),
              ),
            ),
          ),

          // Live header
          _buildLiveHeader(activeBlitz),

          // Content
          Expanded(
            child: votesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.accentCoral),
              ),
              error: (_, _) => _buildError('No se pudieron cargar los votos'),
              data: (votes) {
                return interactionAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.accentCoral),
                  ),
                  error: (_, _) => _buildError('No se pudo cargar la interacción'),
                  data: (interaction) {
                    if (interaction == null) {
                      return _buildError('Interacción no encontrada');
                    }

                    return currentUserAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(color: AppColors.accentCoral),
                      ),
                      error: (_, _) => _buildError('No se pudo cargar el usuario'),
                      data: (currentUser) {
                        return _buildVotingUI(
                          activeBlitz,
                          interaction,
                          votes,
                          currentUser,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveHeader(BlitzModel activeBlitz) {
    // Use the top-level provider — a `FutureProvider` declared inline in
    // `build()` produces a fresh instance every frame and loops forever.
    final groupAsync = activeBlitz.group == null
        ? const AsyncValue<GroupModel?>.data(null)
        : ref.watch(liveBlitzHeaderGroupProvider(activeBlitz.group!));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (activeBlitz.group != null)
                GroupMemberAvatars(
                  groupUrl: activeBlitz.group!,
                  size: 28,
                  overlap: 16,
                  maxDisplay: 2,
                  borderColor: Colors.white.withAlpha(60),
                )
              else
                const SizedBox(width: 48, height: 28),
              const SizedBox(width: 10),
              groupAsync.when(
                loading: () => const SizedBox(),
                error: (_, _) => Text(
                  'Mi Grupo',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textWhite,
                  ),
                ),
                data: (group) => Text(
                  group?.name ?? 'Mi Grupo',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textWhite,
                  ),
                ),
              ),
            ],
          ),
          BlitzTimerWidget(
            blitz: activeBlitz,
            onExpired: () {
              if (mounted) {
                context.go('/home');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVotingUI(
    BlitzModel activeBlitz,
    BlitzInteractionModel interaction,
    List<BlitzVoteModel> votes,
    UserModel? currentUser,
  ) {
    final colors = AppColors.of(context);

    // Safety net: if we landed here but the interaction is not a democratic
    // vote (leader mode), bounce back to the live Blitz screen instead of
    // rendering an empty "0 of 0" voting UI.
    if (!interaction.requiresConsensus && !_consensusResolved) {
      _consensusResolved = true;
      _pollTimer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/blitz');
      });
      return const SizedBox.shrink();
    }

    // Calculate approval stats
    final approvedCount = votes.where((v) => v.isApproved).length;
    final rejectedCount = votes.where((v) => v.isRejected).length;
    final totalCount = votes.length;
    final progress = totalCount > 0 ? approvedCount / totalCount : 0.0;

    // Check if current user has voted
    final currentUserVote = votes.firstWhere(
      (v) => v.user == currentUser?.url,
      orElse: () => BlitzVoteModel(vote: BlitzVoteChoice.pending),
    );
    final hasCurrentUserVoted = currentUserVote.hasVoted;

    // Trust backend consensus_status as single source of truth
    final isRejected = interaction.consensusStatus == ConsensusStatus.rejected;
    final isApproved = interaction.consensusStatus == ConsensusStatus.approved;

    // Auto-handle resolved consensus from polling
    if (!_consensusResolved && (isRejected || isApproved)) {
      _consensusResolved = true;
      _pollTimer?.cancel();

      if (isRejected) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'El grupo rechazó la conexión',
                style: GoogleFonts.dmSans(color: AppColors.textWhite),
              ),
              backgroundColor: AppColors.accentCoral,
              duration: const Duration(seconds: 2),
            ),
          );
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) context.go('/blitz');
          });
        });
      } else if (isApproved) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final match = await ref
              .read(blitzNotifierProvider.notifier)
              .checkAndCreateMatch(interactionUrl: _interactionUrl);

          if (!mounted) return;
          if (match != null && match.id != null) {
            context.go('/blitz/match/${match.id}');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '¡Esperando a que el otro grupo te dé like!',
                  style: GoogleFonts.dmSans(color: AppColors.textWhite),
                ),
                backgroundColor: AppColors.accentIndigo,
                duration: const Duration(seconds: 3),
              ),
            );
            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) context.go('/blitz');
            });
          }
        });
      }
    }

    // Get target group info
    final targetBlitzUrl = interaction.toBlitz;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title section
          Text(
            'Decisión del Grupo',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tu grupo está votando sobre un match',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),

          const SizedBox(height: 20),

          // Progress card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: colors.bgCard,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.accentGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$approvedCount de $totalCount aprobaron',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.accentGreen,
                      ),
                    ),
                    if (rejectedCount > 0)
                      Text(
                        '$rejectedCount rechazaron',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.accentCoral,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Voters list
          ...votes.map((vote) {
            return FutureBuilder<UserModel?>(
              future: _fetchUser(vote.user),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox(height: 74);
                }
                final user = snapshot.data!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VoterCard(
                    user: user,
                    vote: vote,
                    isCurrentUser: user.url == currentUser?.url,
                  ),
                );
              },
            );
          }),

          const SizedBox(height: 20),

          // Target group preview — cache the Future so it runs once per
          // target, not on every rebuild.
          if (targetBlitzUrl != null)
            FutureBuilder<EnrichedBlitz?>(
              future: _targetBlitzFuture(targetBlitzUrl),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox();
                }
                return _buildTargetGroupPreview(snapshot.data!);
              },
            ),

          const SizedBox(height: 24),

          // Vote buttons (only if user hasn't voted)
          if (!hasCurrentUserVoted && currentUserVote.url != null)
            Row(
              children: [
                // Reject button
                Expanded(
                  child: GestureDetector(
                    onTap: _isVoting
                        ? null
                        : () => _castVote(currentUserVote.url!, false),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: colors.badgeCoral,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.accentCoral),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.x,
                              size: 20,
                              color: AppColors.accentCoral,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Rechazar',
                              style: GoogleFonts.dmSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentCoral,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Approve button
                Expanded(
                  child: GestureDetector(
                    onTap: _isVoting
                        ? null
                        : () => _castVote(currentUserVote.url!, true),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.accentGreen, Color(0xFF10B981)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: _isVoting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.check,
                                    size: 20,
                                    color: AppColors.textWhite,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Aprobar',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textWhite,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

          // Back to discovery button
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => context.go('/blitz'),
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Center(
                child: Text(
                  'Volver a descubrir',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetGroupPreview(EnrichedBlitz target) {
    final colors = AppColors.of(context);

    final gradientColors = [
      [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
      [const Color(0xFFFF6B6B), const Color(0xFFFF8E53)],
      [const Color(0xFF22C55E), const Color(0xFF10B981)],
    ];
    final gradColors = gradientColors[target.blitz.id?.remainder(3) ?? 0];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target.groupName,
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${target.memberCount} miembros',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Interest tags
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: target.combinedInterests.take(4).map((interest) {
              final badgeColorsList = [
                colors.badgeYellow,
                colors.badgeGreen,
                colors.badgeCoral,
              ];
              final colorIndex =
                  interest.hashCode.abs() % badgeColorsList.length;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColorsList[colorIndex],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  interest,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    final colors = AppColors.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            LucideIcons.alertCircle,
            size: 48,
            color: AppColors.accentCoral,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: GoogleFonts.dmSans(
              fontSize: 16,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.accentCoral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Volver',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<UserModel?> _fetchUser(String? userUrl) async {
    if (userUrl == null) return null;
    try {
      final api = ref.read(apiClientProvider);
      return await api.getUser(userUrl);
    } catch (_) {
      return null;
    }
  }

  Future<EnrichedBlitz?> _fetchTargetBlitz(String blitzUrl) async {
    // Opponent blitzes/groups 404 for non-member users (BlitzViewSet filters
    // by membership). Try the inline blitz detail; if it succeeds we rely on
    // the serializer's inline group fields rather than firing a separate
    // /groups/{id}/ (which also 404s).
    try {
      final api = ref.read(apiClientProvider);
      final blitz = await api.getBlitz(blitzUrl);
      return EnrichedBlitz(blitz: blitz);
    } catch (_) {
      return null;
    }
  }

  Future<void> _castVote(String voteUrl, bool approve) async {
    setState(() => _isVoting = true);

    try {
      final result = await ref.read(blitzNotifierProvider.notifier).castVote(
            voteUrl: voteUrl,
            approve: approve,
          );

      if (result == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error al votar. Intenta de nuevo.',
                style: GoogleFonts.dmSans(color: AppColors.textWhite),
              ),
              backgroundColor: AppColors.accentCoral,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
        return;
      }

      // Immediately refresh votes to reflect this user's vote
      ref.invalidate(interactionVotesProvider(_interactionUrl));
      ref.invalidate(blitzInteractionProvider(_interactionUrl));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approve
                  ? '¡Voto enviado! Esperando a los demás...'
                  : 'Voto enviado',
              style: GoogleFonts.dmSans(color: AppColors.textWhite),
            ),
            backgroundColor:
                approve ? AppColors.accentGreen : AppColors.of(context).textSecondary,
          ),
        );
      }
      // Polling will detect consensus completion and handle navigation
    } finally {
      if (mounted) setState(() => _isVoting = false);
    }
  }
}
