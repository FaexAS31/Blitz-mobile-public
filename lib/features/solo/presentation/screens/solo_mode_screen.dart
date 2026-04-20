import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/swipe_deck/swipe_deck.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import '../../providers/solo_providers.dart';
import '../widgets/solo_action_buttons.dart';
import '../widgets/solo_swipe_card.dart';

/// Full-screen Solo Mode swipe experience for discovering individual users.
class SoloModeScreen extends ConsumerStatefulWidget {
  const SoloModeScreen({super.key});

  @override
  ConsumerState<SoloModeScreen> createState() => _SoloModeScreenState();
}

class _SoloModeScreenState extends ConsumerState<SoloModeScreen> {
  bool _showLikedOverlay = false;
  int _soloSwipeCount = 0;
  final SwipeDeckController _deckController = SwipeDeckController();
  final List<({int index, bool wasLike, int? userId})> _swipeHistory = [];
  static const int _prefetchThreshold = 3;
  bool _prefetchInFlight = false;
  // Edge-triggered prefetch: remember the last (index, deckSignature) pair so
  // the refresh fires ONCE per shallow-deck transition. Level-triggered
  // checks kept re-firing while the deck stayed shallow, which hot-looped
  // GET /users/discoverable/ and tripped 429 throttling.
  int _lastPrefetchIndex = -1;
  String? _lastPrefetchSignature;

  @override
  void initState() {
    super.initState();
    _showInfoPopupIfNeeded();
  }

  Future<void> _showInfoPopupIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('solo_mode_info_seen') == true) return;

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.of(context).bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final colors = AppColors.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Icon(LucideIcons.compass, size: 40, color: AppColors.accentCoral),
              const SizedBox(height: 16),
              Text(
                'Welcome to Solo Mode',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Discover people nearby and connect 1-on-1. '
                'Swipe right to send a connection request. '
                'If they swipe right too, you can coordinate and start a Blitz together!',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      'Got it!',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    await prefs.setBool('solo_mode_info_seen', true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final usersAsync = ref.watch(discoverableUsersProvider);
    final currentIndex = ref.watch(soloSwipeIndexProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: Stack(
        children: [
          // Main content
          usersAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.accentCoral),
            ),
            error: (error, _) => _buildError(colors),
            data: (users) {
              if (users.isEmpty || currentIndex >= users.length) {
                return _buildEmpty(colors);
              }
              // Edge-triggered prefetch. Only refetches when the
              // (currentIndex, deck contents) pair changes — otherwise the
              // refreshed deck is still shallow and we'd loop forever on
              // GET /users/discoverable/ (hitting 429 throttling).
              final signature = users.map((u) => u.id).join(',');
              final shallow =
                  users.length - currentIndex <= _prefetchThreshold;
              final changed = _lastPrefetchIndex != currentIndex ||
                  _lastPrefetchSignature != signature;
              if (!_prefetchInFlight && shallow && changed) {
                _prefetchInFlight = true;
                _lastPrefetchIndex = currentIndex;
                _lastPrefetchSignature = signature;
                Future.microtask(() async {
                  if (!mounted) return;
                  try {
                    ref.invalidate(discoverableUsersProvider);
                    await ref.read(discoverableUsersProvider.future);
                  } catch (_) {
                    // Swallow — user will see the next swipe or empty state.
                  } finally {
                    if (mounted) _prefetchInFlight = false;
                  }
                });
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 56,
                      bottom: 120,
                      left: 12,
                      right: 12,
                    ),
                    child: SwipeDeck<DiscoverableUserModel>(
                      items: users,
                      currentIndex: currentIndex,
                      itemKey: (u) => u.id,
                      cardBuilder: (context, u) => SoloSwipeCard(user: u),
                      controller: _deckController,
                      canSwipeRight: (_) => _canLike(),
                      onSwipeRejected: (_, dir) {
                        if (dir == SwipeDirection.right) {
                          UpgradePromptSheet.show(
                              context, 'max_solo_connections');
                        }
                      },
                      onSwipeRight: _onLike,
                      onSwipeLeft: _onSkip,
                    ),
                  ),

                  // Action buttons at bottom
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: MediaQuery.of(context).padding.bottom + 24,
                    child: SoloActionButtons(
                      onSkip: () => _deckController.swipeLeft(),
                      onLike: () => _deckController.swipeRight(),
                      onUndo: _swipeHistory.isEmpty ? null : _undo,
                    ),
                  ),
                ],
              );
            },
          ),

          // "Liked!" overlay toast
          if (_showLikedOverlay)
            Positioned(
              left: 0,
              right: 0,
              top: MediaQuery.of(context).size.height * 0.38,
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: _showLikedOverlay ? 1.0 : 0.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF4D6A), Color(0xFFFF8A50)],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF4D6A).withAlpha(80),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.heartHandshake,
                            size: 20, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          '¡Conexión enviada!',
                          style: GoogleFonts.dmSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Floating header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 16,
                right: 16,
                bottom: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.bgPage,
                    colors.bgPage.withValues(alpha: 0.9),
                    colors.bgPage.withValues(alpha: 0),
                  ],
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.border),
                      ),
                      child: Icon(
                        LucideIcons.arrowLeft,
                        size: 20,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Solo Mode',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  // Remaining count badge
                  usersAsync.whenOrNull(
                        data: (users) {
                          final remaining = users.length - currentIndex;
                          if (remaining <= 0) return const SizedBox();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.bgCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              '$remaining left',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.textSecondary,
                              ),
                            ),
                          );
                        },
                      ) ??
                      const SizedBox(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _canLike() {
    final features = ref.read(planFeaturesProvider);
    return features.canCreate('max_solo_connections', _soloSwipeCount);
  }

  void _recordSwipe({required bool wasLike, int? userId}) {
    final indexBefore = ref.read(soloSwipeIndexProvider);
    _swipeHistory.add(
        (index: indexBefore, wasLike: wasLike, userId: userId));
    if (_swipeHistory.length > 5) _swipeHistory.removeAt(0);
    ref.read(soloSwipeIndexProvider.notifier).state++;
    if (wasLike) _soloSwipeCount++;
    setState(() {});
  }

  void _undo() {
    if (_swipeHistory.isEmpty) return;
    final last = _swipeHistory.removeLast();
    ref.read(soloSwipeIndexProvider.notifier).state = last.index;
    if (last.wasLike && _soloSwipeCount > 0) _soloSwipeCount--;
    if (last.userId != null) {
      ref.read(skippedUsersProvider.notifier).unskip(last.userId!);
    }
    setState(() {});
  }

  void _onSkip(DiscoverableUserModel user) {
    ref.read(skippedUsersProvider.notifier).skip(user.id);
    _recordSwipe(wasLike: false, userId: user.id);
  }

  Future<void> _onLike(DiscoverableUserModel user) async {
    setState(() => _showLikedOverlay = true);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showLikedOverlay = false);
    });

    _recordSwipe(wasLike: true, userId: user.id);

    try {
      final api = ref.read(apiClientProvider);
      final result = await api.soloSwipe(user.id);
      if (!mounted) return;
      if (result.isMatch) {
        ref.read(recentSoloMatchUserProvider.notifier).state = user;
        ref.read(activeSoloMatchIdProvider.notifier).state =
            result.soloMatchId;
        ref.read(activeSoloMatchChatIdProvider.notifier).state =
            result.chatId;
        context.push('/solo/match/${result.soloMatchId ?? 0}');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudo enviar la conexión',
            style: GoogleFonts.dmSans(),
          ),
          backgroundColor: AppColors.accentCoral,
        ),
      );
    }
  }

  Widget _buildEmpty(AppColorSet colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colors.badgeCoral.withAlpha(120),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.compass,
                color: AppColors.accentCoral,
                size: 40,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No more users nearby',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Check back later for new people to connect with!',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () async {
                ref.read(soloSwipeIndexProvider.notifier).state = 0;
                ref.invalidate(discoverableUsersProvider);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.accentCoral,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Refresh',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                await ref.read(skippedUsersProvider.notifier).clear();
                ref.read(soloSwipeIndexProvider.notifier).state = 0;
                ref.invalidate(discoverableUsersProvider);
              },
              child: Text(
                'Ver descartados de nuevo',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colors.textSecondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(AppColorSet colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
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
              'No se pudo cargar usuarios',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => ref.invalidate(discoverableUsersProvider),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.accentCoral,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Reintentar',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => context.pop(),
              child: Text(
                'Volver',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
