import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../features/blitz/providers/blitz_providers.dart';

/// Floating banner shown when a Blitz is active and the user is NOT on the Blitz tab.
/// Displays a countdown timer and navigates to the Blitz tab on tap.
class LiveBlitzBanner extends ConsumerStatefulWidget {
  const LiveBlitzBanner({
    super.key,
    required this.currentTabIndex,
    required this.onNavigateToBlitz,
  });

  final int currentTabIndex;
  final VoidCallback onNavigateToBlitz;

  @override
  ConsumerState<LiveBlitzBanner> createState() => _LiveBlitzBannerState();
}

class _LiveBlitzBannerState extends ConsumerState<LiveBlitzBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  Timer? _countdownTimer;
  int _secondsRemaining = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _countdownTimer?.cancel();
    _secondsRemaining = seconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _countdownTimer?.cancel();
      }
    });
  }

  String get _timeDisplay {
    final m = _secondsRemaining ~/ 60;
    final s = _secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // Don't show on Blitz tab (index 2)
    if (widget.currentTabIndex == 2) return const SizedBox.shrink();

    final blitzAsync = ref.watch(activeBlitzProvider);

    return blitzAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (blitz) {
        if (blitz == null || !blitz.isActive) return const SizedBox.shrink();

        // Initialize countdown from blitz data
        final remaining = blitz.localTimeRemainingSeconds;
        if (_countdownTimer == null || !_countdownTimer!.isActive) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _startCountdown(remaining);
          });
        }

        final isUrgent = _secondsRemaining > 0 && _secondsRemaining < 60;

        return Positioned(
          bottom: 80,
          right: 16,
          child: GestureDetector(
            onTap: widget.onNavigateToBlitz,
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: child,
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentCoral.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.zap, size: 18, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      _secondsRemaining > 0 ? _timeDisplay : 'LIVE',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isUrgent
                            ? AppColors.accentYellow
                            : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
