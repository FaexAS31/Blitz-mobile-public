import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Subtle full-screen directional gradient hint that fades in as the user
/// drags a card sideways. Lives behind the cards, doesn't intercept gestures.
class SwipeDirectionalHint extends StatelessWidget {
  const SwipeDirectionalHint({
    super.key,
    required this.progress,
    required this.isRight,
  });

  final double progress;
  final bool isRight;

  @override
  Widget build(BuildContext context) {
    if (progress < 0.05) return const SizedBox.shrink();
    final color = isRight ? AppColors.accentGreen : AppColors.accentCoral;
    final alpha = (progress * 0.18).clamp(0.0, 0.18);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isRight ? Alignment.centerRight : Alignment.centerLeft,
          end: isRight ? Alignment.centerLeft : Alignment.centerRight,
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.55],
        ),
      ),
    );
  }
}

/// Stamp overlay rendered on top of the front card while dragging. Shows a
/// large rotated CONECTAR / SKIP label that scales with progress.
class SwipeStampOverlay extends StatelessWidget {
  const SwipeStampOverlay({
    super.key,
    required this.progress,
    required this.isLike,
    required this.likeLabel,
    required this.skipLabel,
  });

  final double progress;
  final bool isLike;
  final String likeLabel;
  final String skipLabel;

  @override
  Widget build(BuildContext context) {
    final accent = isLike ? AppColors.accentGreen : AppColors.accentCoral;
    final fade = progress.clamp(0.0, 1.0);
    final wash = (fade * 0.22).clamp(0.0, 0.22);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Color wash inside the card border radius.
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: accent.withValues(alpha: wash),
          ),
        ),
        if (fade > 0.25)
          Center(
            child: Transform.rotate(
              angle: isLike ? -math.pi / 12 : math.pi / 12,
              child: Opacity(
                opacity: fade,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 4),
                    borderRadius: BorderRadius.circular(12),
                    color: accent.withValues(alpha: 0.32),
                  ),
                  child: Text(
                    isLike ? likeLabel : skipLabel,
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// End-of-deck state. Shown when the deck runs out of cards. Reusable across
/// Blitz and Solo Mode discovery.
class SwipeDeckEmptyState extends StatelessWidget {
  const SwipeDeckEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.tone = SwipeDeckEmptyTone.light,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String primaryActionLabel;
  final VoidCallback onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final SwipeDeckEmptyTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = tone == SwipeDeckEmptyTone.dark;
    final textPrimary = isDark ? Colors.white : colors.textPrimary;
    final textSecondary =
        isDark ? Colors.white.withValues(alpha: 0.65) : colors.textSecondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.accentCoral.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: AppColors.accentCoral),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: onPrimaryAction,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.gradientStart,
                      AppColors.gradientEnd,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentCoral.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Text(
                  primaryActionLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            if (secondaryActionLabel != null && onSecondaryAction != null) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: onSecondaryAction,
                child: Text(
                  secondaryActionLabel!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum SwipeDeckEmptyTone { light, dark }
