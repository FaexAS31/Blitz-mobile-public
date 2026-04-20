import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import '../../../../shared/widgets/swipe_deck/swipe_deck.dart';
import '../../../../shared/widgets/swipe_deck/swipe_deck_overlays.dart';
import '../../providers/blitz_providers.dart';
import '../widgets/blitz_action_buttons.dart';
import '../widgets/blitz_swipe_card.dart';
import '../widgets/blitz_timer_widget.dart';

/// Immersive live Blitz session screen.
/// Full-screen swipe cards with floating header and action bar.
class BlitzLiveScreen extends ConsumerStatefulWidget {
  const BlitzLiveScreen({super.key});

  @override
  ConsumerState<BlitzLiveScreen> createState() => _BlitzLiveScreenState();
}

class _BlitzLiveScreenState extends ConsumerState<BlitzLiveScreen> {
  int _currentIndex = 0;
  bool _showLikedOverlay = false;
  int _swipeCount = 0;
  bool _swipeCountInitialized = false;
  final SwipeDeckController _deckController = SwipeDeckController();
  final List<({int index, bool wasLike})> _swipeHistory = [];
  static const int _prefetchThreshold = 3;
  bool _prefetchInFlight = false;
  String? _prefetchListenedGroup;
  ProviderSubscription<AsyncValue<List<EnrichedBlitz>>>? _prefetchSub;
  // Edge-triggered prefetch guard: only refetch when (index, deck) pair
  // actually changes. Otherwise a shallow-but-unchanged deck loops
  // invalidate → rebuild → invalidate forever.
  int _lastPrefetchIndex = -1;
  String? _lastPrefetchSignature;

  @override
  void dispose() {
    _prefetchSub?.close();
    super.dispose();
  }

  /// Register (or re-register) the prefetch listener whenever the active
  /// blitz's group changes. Kept outside of `build()` — doing it inside
  /// made a fresh provider subscription on every rebuild which, combined
  /// with `ref.invalidate + ref.read`, spun the backend in a hot loop.
  void _ensurePrefetchListener(String? groupUrl) {
    if (_prefetchListenedGroup == groupUrl && _prefetchSub != null) return;
    _prefetchSub?.close();
    _prefetchListenedGroup = groupUrl;
    _prefetchSub = ref.listenManual<AsyncValue<List<EnrichedBlitz>>>(
      enrichedDiscoverableBlitzesProvider(groupUrl),
      (prev, next) {
        final list = next.valueOrNull;
        if (list == null || list.isEmpty) return;
        if (_prefetchInFlight) return;
        if (list.length - _currentIndex > _prefetchThreshold) return;
        final signature = list.map((b) => b.blitz.id ?? b.blitz.url).join(',');
        final changed = _lastPrefetchIndex != _currentIndex ||
            _lastPrefetchSignature != signature;
        if (!changed) return;
        _lastPrefetchIndex = _currentIndex;
        _lastPrefetchSignature = signature;
        _prefetchInFlight = true;
        Future.microtask(() async {
          if (!mounted) return;
          try {
            ref.invalidate(enrichedDiscoverableBlitzesProvider(groupUrl));
            await ref.read(
              enrichedDiscoverableBlitzesProvider(groupUrl).future,
            );
          } catch (_) {
            // Swallow — empty-state UI will take over on failure.
          } finally {
            if (mounted) _prefetchInFlight = false;
          }
        });
      },
    );
  }

  void _initSwipeCount(BlitzModel blitz) {
    if (_swipeCountInitialized || blitz.url == null) return;
    _swipeCountInitialized = true;
    // Fetch actual swipe count from backend to survive screen rebuilds
    final api = ref.read(apiClientProvider);
    api.getBlitzInteractions(fromBlitzUrl: blitz.url!).then((interactions) {
      if (mounted && interactions.length > _swipeCount) {
        setState(() => _swipeCount = interactions.length);
      }
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final activeBlitzAsync = ref.watch(activeBlitzProvider);

    return activeBlitzAsync.when(
      loading: () => Scaffold(
        backgroundColor: Colors.black,
        body: _buildImmersiveSkeleton(),
      ),
      error: (_, _) => _buildError('No se pudo cargar la sesión Blitz'),
      data: (activeBlitz) {
        if (activeBlitz == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.accentCoral),
            ),
          );
        }

        _initSwipeCount(activeBlitz);
        return _buildLiveScreen(activeBlitz);
      },
    );
  }

  Widget _buildLiveScreen(BlitzModel activeBlitz) {
    _ensurePrefetchListener(activeBlitz.group);
    final enrichedBlitzesAsync = ref.watch(
      enrichedDiscoverableBlitzesProvider(activeBlitz.group),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: enrichedBlitzesAsync.when(
        loading: () => _buildImmersiveSkeleton(),
        error: (_, _) => _buildNoGroupsFound(activeBlitz),
        data: (blitzes) {
          if (blitzes.isEmpty) {
            return _buildNoGroupsFound(activeBlitz);
          }

          if (_currentIndex >= blitzes.length) {
            return _buildEndOfDeck(activeBlitz);
          }

          final currentBlitz = blitzes[_currentIndex];

          // Calculate common interests
          final currentProfile =
              ref.watch(currentProfileProvider).valueOrNull;
          final userInterests = currentProfile?.interests ?? [];
          final commonCount = currentBlitz.combinedInterests
              .where((i) => userInterests
                  .any((ui) => ui.toLowerCase() == i.toLowerCase()))
              .length;

          return Stack(
            fit: StackFit.expand,
            children: [
              // Full-screen swipe deck. Reserve top space for the floating
              // header and bottom space for the action bar + safe area so
              // the card's info panel never sits under the buttons.
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 8,
                    right: 8,
                    top: MediaQuery.of(context).padding.top + 56,
                    bottom: MediaQuery.of(context).padding.bottom + 140,
                  ),
                  child: SwipeDeck<EnrichedBlitz>(
                    items: blitzes,
                    currentIndex: _currentIndex,
                    itemKey: (b) => b.blitz.id ?? b.blitz.url ?? b.groupName,
                    padding: EdgeInsets.zero,
                    cardBuilder: (context, b) => BlitzSwipeCard(
                      enrichedBlitz: b,
                      commonInterestsCount: identical(b, currentBlitz)
                          ? commonCount
                          : 0,
                    ),
                    controller: _deckController,
                    canSwipeRight: (_) => _canLike(),
                    onSwipeRejected: (_, dir) {
                      if (dir == SwipeDirection.right) {
                        UpgradePromptSheet.show(
                            context, 'max_swipes_per_blitz');
                      }
                    },
                    onSwipeRight: (blitz) => _handleLike(activeBlitz, blitz),
                    onSwipeLeft: (blitz) => _handleSkip(activeBlitz, blitz),
                    onTap: _showGroupInfo,
                  ),
                ),
              ),

              // Floating live header (glassmorphism)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _buildFloatingHeader(activeBlitz),
              ),

              // Floating action buttons at bottom
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildFloatingActions(activeBlitz),
              ),

              // Deck counter chip (top-right, below header).
              Positioned(
                top: MediaQuery.of(context).padding.top + 64,
                right: 16,
                child: DeckCounterChip(
                  remaining: blitzes.length - _currentIndex,
                  total: blitzes.length,
                ),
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
                            const Icon(LucideIcons.heart,
                                size: 20, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              '¡Like enviado!',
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
            ],
          );
        },
      ),
    );
  }

  Widget _buildFloatingHeader(BlitzModel activeBlitz) {
    // IMPORTANT: use the top-level `liveBlitzHeaderGroupProvider` — declaring
    // a `FutureProvider` inside `build()` creates a new instance every frame,
    // which triggered an infinite `/api/groups/{id}/` loop.
    final groupAsync = activeBlitz.group == null
        ? const AsyncValue<GroupModel?>.data(null)
        : ref.watch(liveBlitzHeaderGroupProvider(activeBlitz.group!));

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 8,
            left: 20,
            right: 20,
            bottom: 12,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.gradientStart.withValues(alpha: 0.9),
                AppColors.gradientEnd.withValues(alpha: 0.85),
              ],
            ),
          ),
          child: Row(
            children: [
              // Live dot + group name
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withAlpha(120),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: groupAsync.when(
                  loading: () => Text(
                    'Cargando...',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  error: (_, _) => Text(
                    'EN VIVO',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  data: (group) => Text(
                    'EN VIVO \u2022 ${group?.name ?? 'Mi Grupo'}',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              // Timer
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: BlitzTimerWidget(
                  blitz: activeBlitz,
                  onExpired: _handleBlitzExpired,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActions(BlitzModel activeBlitz) {
    final canUndo = _swipeHistory.isNotEmpty;
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 16,
            bottom: MediaQuery.of(context).padding.bottom + 16,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Action buttons trigger animated swipes via the deck controller
              // so taps look identical to gesture swipes.
              BlitzActionButtons(
                onSkip: () => _deckController.swipeLeft(),
                onLike: () => _deckController.swipeRight(),
                onInfo: _showCurrentInfo,
                onUndo: canUndo ? _undo : null,
              ),
              const SizedBox(height: 12),
              // End Blitz link
              GestureDetector(
                onTap: () => _handleEndBlitz(activeBlitz),
                child: Text(
                  'Terminar',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withAlpha(140),
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white.withAlpha(80),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCurrentInfo() {
    final blitzes = ref
            .read(enrichedDiscoverableBlitzesProvider(
                ref.read(activeBlitzProvider).valueOrNull?.group))
            .valueOrNull ??
        [];
    if (_currentIndex < blitzes.length) {
      _showGroupInfo(blitzes[_currentIndex]);
    }
  }

  bool _canLike() {
    final features = ref.read(planFeaturesProvider);
    return features.canCreate('max_swipes_per_blitz', _swipeCount);
  }

  void _undo() {
    if (_swipeHistory.isEmpty) return;
    final last = _swipeHistory.removeLast();
    setState(() {
      _currentIndex = last.index;
      if (last.wasLike && _swipeCount > 0) _swipeCount--;
    });
  }

  Widget _buildImmersiveSkeleton() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black,
            const Color(0xFF1A1A1A),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 60),
              // Card-shaped skeleton
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    // Avatars row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShimmerCircle(size: 72),
                        const SizedBox(width: 16),
                        ShimmerCircle(size: 72),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Name placeholder
                    ShimmerBox(
                      width: 180,
                      height: 24,
                      borderRadius: 8,
                    ),
                    const SizedBox(height: 12),
                    // Subtitle
                    ShimmerBox(
                      width: 120,
                      height: 16,
                      borderRadius: 6,
                    ),
                    const SizedBox(height: 32),
                    // Interest chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShimmerBox(
                          width: 80,
                          height: 32,
                          borderRadius: 16,
                        ),
                        const SizedBox(width: 8),
                        ShimmerBox(
                          width: 90,
                          height: 32,
                          borderRadius: 16,
                        ),
                        const SizedBox(width: 8),
                        ShimmerBox(
                          width: 70,
                          height: 32,
                          borderRadius: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShimmerBox(
                          width: 85,
                          height: 32,
                          borderRadius: 16,
                        ),
                        const SizedBox(width: 8),
                        ShimmerBox(
                          width: 75,
                          height: 32,
                          borderRadius: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoGroupsFound(BlitzModel activeBlitz) {
    final colors = AppColors.of(context);

    return Stack(
      children: [
        Center(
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
                    LucideIcons.users,
                    size: 48,
                    color: colors.textPlaceholder,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Sin grupos cerca',
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'No hay otros grupos con sesiones Blitz activas en este momento. ¡Vuelve pronto!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                GestureDetector(
                  onTap: () => _handleEndBlitz(activeBlitz),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: colors.badgeCoral,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.power,
                            size: 16, color: AppColors.accentCoral),
                        const SizedBox(width: 8),
                        Text(
                          'Terminar Blitz',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentCoral,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(String message) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.alertCircle,
                size: 48, color: AppColors.accentCoral),
            const SizedBox(height: 16),
            Text(
              message,
              style: GoogleFonts.dmSans(
                  fontSize: 16, color: colors.textPrimary),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => context.go('/home'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.accentCoral,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Volver al inicio',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showGroupInfo(EnrichedBlitz blitz) {
    final colors = AppColors.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              blitz.groupName,
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${blitz.memberCount} miembros',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            if (blitz.displayMembers.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Miembros',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: blitz.displayMembers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) {
                    final m = blitz.displayMembers[i];
                    final name = m.user.firstName.trim().isNotEmpty
                        ? m.user.firstName
                        : 'Usuario';
                    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
                    final photo = m.user.profilePhoto;
                    final fallback = Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.accentIndigo,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: GoogleFonts.bricolageGrotesque(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                    return SizedBox(
                      width: 64,
                      child: Column(
                        children: [
                          (photo != null && photo.isNotEmpty)
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: photo,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    placeholder: (_, _) => fallback,
                                    errorWidget: (_, _, _) => fallback,
                                  ),
                                )
                              : fallback,
                          const SizedBox(height: 6),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            if (blitz.activityNote != null) ...[
              const SizedBox(height: 16),
              Text(
                'Buscan:',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                blitz.activityNote!,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Intereses',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: blitz.combinedInterests
                  .map((i) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          i,
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: colors.textPrimary,
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _handleBlitzExpired() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'La sesión Blitz ha expirado',
            style: GoogleFonts.dmSans(color: AppColors.textWhite),
          ),
          backgroundColor: AppColors.accentCoral,
        ),
      );
      ref.invalidate(activeBlitzProvider);
    }
  }

  void _advanceOptimistic({required bool wasLike}) {
    final indexBefore = _currentIndex;
    setState(() {
      _swipeHistory.add((index: indexBefore, wasLike: wasLike));
      if (_swipeHistory.length > 5) {
        _swipeHistory.removeAt(0);
      }
      _currentIndex++;
      if (wasLike) _swipeCount++;
    });
  }

  void _rollbackAdvance({required bool wasLike}) {
    setState(() {
      if (_currentIndex > 0) _currentIndex--;
      if (wasLike && _swipeCount > 0) _swipeCount--;
      if (_swipeHistory.isNotEmpty) _swipeHistory.removeLast();
    });
  }

  Future<void> _handleSkip(
      BlitzModel activeBlitz, EnrichedBlitz targetBlitz) async {
    if (activeBlitz.url == null || targetBlitz.blitz.url == null) return;
    _advanceOptimistic(wasLike: false);

    try {
      await ref.read(blitzNotifierProvider.notifier).skipBlitz(
            fromBlitzUrl: activeBlitz.url!,
            toBlitzUrl: targetBlitz.blitz.url!,
          );
    } catch (_) {
      if (!mounted) return;
      _rollbackAdvance(wasLike: false);
      _showRetrySnackbar(
          'No se pudo registrar el skip', () => _handleSkip(activeBlitz, targetBlitz));
    }
  }

  Future<void> _handleLike(
      BlitzModel activeBlitz, EnrichedBlitz targetBlitz) async {
    if (activeBlitz.url == null || targetBlitz.blitz.url == null) return;

    setState(() => _showLikedOverlay = true);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showLikedOverlay = false);
    });

    _advanceOptimistic(wasLike: true);
    final isDemocratic = activeBlitz.swipeMode == SwipeMode.democratic;

    try {
      final interaction =
          await ref.read(blitzNotifierProvider.notifier).likeBlitz(
                fromBlitzUrl: activeBlitz.url!,
                toBlitzUrl: targetBlitz.blitz.url!,
                requiresConsensus: isDemocratic,
              );

      if (interaction == null || !mounted) return;

      if (isDemocratic) {
        if (interaction.id != null) {
          context.push('/blitz/consensus/${interaction.id}');
        }
        return;
      }

      // Leader mode: check mutual match. If yes, navigate to celebration.
      final api = ref.read(apiClientProvider);
      final isMutual = await api.checkMutualLikeByUrl(
        ourBlitzUrl: activeBlitz.url!,
        theirBlitzUrl: targetBlitz.blitz.url!,
      );
      if (!mounted || !isMutual) return;

      final ourId = _extractIdFromUrl(activeBlitz.url!);
      final theirId = _extractIdFromUrl(targetBlitz.blitz.url!);
      if (ourId == null || theirId == null) return;

      final result =
          await api.confirmMatch(ourBlitzId: ourId, theirBlitzId: theirId);
      if (!mounted) return;
      _showMatchCelebration(targetBlitz, result.matchId, result.chatId);
    } catch (_) {
      if (!mounted) return;
      _rollbackAdvance(wasLike: true);
      _showRetrySnackbar(
          'No se pudo enviar el like', () => _handleLike(activeBlitz, targetBlitz));
    }
  }

  void _showRetrySnackbar(String message, VoidCallback onRetry) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.dmSans()),
        backgroundColor: AppColors.accentCoral,
        action: SnackBarAction(
          label: 'Reintentar',
          textColor: Colors.white,
          onPressed: onRetry,
        ),
      ),
    );
  }

  Widget _buildEndOfDeck(BlitzModel activeBlitz) {
    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SwipeDeckEmptyState(
            tone: SwipeDeckEmptyTone.dark,
            icon: LucideIcons.flame,
            title: 'Ya viste todos por ahora',
            subtitle:
                'Buscaremos más grupos en unos segundos. También puedes refrescar.',
            primaryActionLabel: 'Buscar más',
            onPrimaryAction: () {
              setState(() => _currentIndex = 0);
              ref.invalidate(
                  enrichedDiscoverableBlitzesProvider(activeBlitz.group));
            },
            secondaryActionLabel: 'Terminar Blitz',
            onSecondaryAction: () => _handleEndBlitz(activeBlitz),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildFloatingHeader(activeBlitz),
          ),
        ],
      ),
    );
  }

  int? _extractIdFromUrl(String url) {
    final match = RegExp(r'/(\d+)/?$').firstMatch(url);
    return match != null ? int.tryParse(match.group(1)!) : null;
  }

  void _showMatchCelebration(EnrichedBlitz targetBlitz, int matchId, int chatId) {
    context.push('/blitz/match/$matchId');
  }

  Future<void> _handleEndBlitz(BlitzModel blitz) async {
    final colors = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '¿Terminar Blitz?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Tu grupo ya no será visible para otros.',
          style: GoogleFonts.dmSans(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar',
                style:
                    GoogleFonts.dmSans(color: colors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Terminar',
                style: GoogleFonts.dmSans(color: AppColors.accentCoral)),
          ),
        ],
      ),
    );

    if (confirmed == true && blitz.url != null) {
      await ref.read(blitzNotifierProvider.notifier).endBlitz(blitz.url!);
      ref.invalidate(activeBlitzProvider);
    }
  }
}
