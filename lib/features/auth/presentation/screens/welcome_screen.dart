import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../../../shared/widgets/secondary_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Logo
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(
                  LucideIcons.zap,
                  color: AppColors.textWhite,
                  size: 42,
                ),
              ),
              const SizedBox(height: 20),

              // Brand
              Text(
                'SquadUp',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),

              // Tagline
              Text(
                'Matches grupales para la vida real',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: colors.textSecondary,
                  letterSpacing: 0.2,
                ),
              ),

              const SizedBox(height: 36),

              // Value props
              _ValueProp(
                icon: LucideIcons.zap,
                iconColor: AppColors.accentCoral,
                bgColor: colors.badgeCoral,
                title: 'Blitz',
                subtitle: 'Conéctate EN VIVO para encontrar grupos',
              ),
              const SizedBox(height: 12),
              _ValueProp(
                icon: LucideIcons.heart,
                iconColor: AppColors.accentGreen,
                bgColor: colors.badgeGreen,
                title: 'Match',
                subtitle: 'Conéctate con grupos para siempre',
              ),
              const SizedBox(height: 12),
              _ValueProp(
                icon: LucideIcons.camera,
                iconColor: AppColors.accentIndigo,
                bgColor: colors.badgeIndigo,
                title: 'Recuerdos',
                subtitle: 'Guarda fotos y recuerdos compartidos',
              ),

              const Spacer(flex: 2),

              // CTAs
              GradientButton(
                text: 'Comenzar',
                icon: LucideIcons.arrowRight,
                onPressed: () => context.go('/register'),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                text: 'Ya tengo una cuenta',
                onPressed: () => context.go('/login'),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _ValueProp extends StatelessWidget {
  const _ValueProp({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '—',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: colors.textPlaceholder,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      color: colors.textSecondary,
                    ),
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
}
