import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

class BlitzBanner extends StatelessWidget {
  const BlitzBanner({
    super.key,
    this.onTap,
  });

  /// Callback when the banner or "Go Live" button is tapped.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(46),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(LucideIcons.zap,
                color: AppColors.textWhite, size: 24),
          ),
          const SizedBox(height: 20),
          Text(
            'Iniciar Blitz',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.textWhite,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Conéctate EN VIVO y descubre\ngrupos cerca listos para conocerse.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withAlpha(200),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ir en vivo',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentCoral,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(LucideIcons.arrowRight,
                    color: AppColors.accentCoral, size: 16),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}
