import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

/// Action buttons for the Blitz swipe interface (Undo, Skip, Like, Info).
class BlitzActionButtons extends StatelessWidget {
  const BlitzActionButtons({
    super.key,
    required this.onSkip,
    required this.onLike,
    required this.onInfo,
    this.onUndo,
    this.isLoading = false,
  });

  final VoidCallback onSkip;
  final VoidCallback onLike;
  final VoidCallback onInfo;
  final VoidCallback? onUndo;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Undo (only when history exists)
        _ActionButton(
          icon: LucideIcons.undo2,
          iconSize: 22,
          size: 52,
          iconColor: onUndo == null
              ? colors.textPlaceholder
              : AppColors.accentIndigo,
          backgroundColor: colors.bgCard,
          borderColor: colors.border,
          onTap: onUndo,
        ),
        const SizedBox(width: 16),
        // Skip
        _ActionButton(
          icon: LucideIcons.x,
          iconSize: 28,
          size: 64,
          iconColor: colors.textSecondary,
          backgroundColor: colors.bgCard,
          borderColor: colors.border,
          onTap: isLoading ? null : onSkip,
        ),
        const SizedBox(width: 16),
        // Like (larger)
        _ActionButton(
          icon: LucideIcons.heart,
          iconSize: 36,
          size: 80,
          iconColor: AppColors.textWhite,
          gradient: const LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          onTap: isLoading ? null : onLike,
          showLoader: isLoading,
        ),
        const SizedBox(width: 16),
        // Info
        _ActionButton(
          icon: LucideIcons.info,
          iconSize: 28,
          size: 64,
          iconColor: colors.textSecondary,
          backgroundColor: colors.bgCard,
          borderColor: colors.border,
          onTap: isLoading ? null : onInfo,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.iconSize,
    required this.size,
    required this.iconColor,
    this.backgroundColor,
    this.borderColor,
    this.gradient,
    this.onTap,
    this.showLoader = false,
  });

  final IconData icon;
  final double iconSize;
  final double size;
  final Color iconColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final bool showLoader;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: gradient == null ? backgroundColor : null,
          gradient: gradient,
          shape: BoxShape.circle,
          border: borderColor != null
              ? Border.all(color: borderColor!, width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: showLoader
              ? SizedBox(
                  width: iconSize * 0.7,
                  height: iconSize * 0.7,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: iconColor,
                  ),
                )
              : Icon(icon, size: iconSize, color: iconColor),
        ),
      ),
    );
  }
}
