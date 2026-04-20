import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';

/// Modal bottom sheet prompting the user to upgrade to Premium.
///
/// Shows a feature-specific message explaining what limit was reached,
/// with a CTA to view plans.
class UpgradePromptSheet extends StatelessWidget {
  const UpgradePromptSheet({super.key, required this.featureKey});

  final String featureKey;

  /// Show the upgrade prompt for a given feature key.
  static Future<void> show(BuildContext context, String featureKey) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => UpgradePromptSheet(featureKey: featureKey),
    );
  }

  static const _messages = <String, ({String title, String description, IconData icon})>{
    'max_groups': (
      title: 'Límite de grupos alcanzado',
      description: 'Has alcanzado el máximo de grupos en el plan gratuito. Actualiza a Premium para crear grupos ilimitados.',
      icon: LucideIcons.users,
    ),
    'max_blitz_per_week': (
      title: 'Límite de Blitz semanal',
      description: 'Has usado todos tus Blitz esta semana. Actualiza a Premium para sesiones ilimitadas.',
      icon: LucideIcons.zap,
    ),
    'max_swipes_per_blitz': (
      title: 'Swipes agotados',
      description: 'Has alcanzado el máximo de swipes en esta sesión. Actualiza a Premium para swipes ilimitados.',
      icon: LucideIcons.heart,
    ),
    'max_solo_connections': (
      title: 'Conexiones solo agotadas',
      description: 'Has alcanzado el máximo de conexiones individuales. Actualiza a Premium para conexiones ilimitadas.',
      icon: LucideIcons.heartHandshake,
    ),
    'advanced_filters': (
      title: 'Filtros avanzados',
      description: 'Los filtros avanzados son una función Premium. Actualiza para encontrar mejores matches.',
      icon: LucideIcons.slidersHorizontal,
    ),
    'voice_chat': (
      title: 'Chat de voz',
      description: 'El chat de voz es una función Premium. Actualiza para hablar con tus matches.',
      icon: LucideIcons.mic,
    ),
    'full_heat_map': (
      title: 'Heat Map completo',
      description: 'El Heat Map detallado es una función Premium. Actualiza para ver análisis avanzados.',
      icon: LucideIcons.map,
    ),
    'detailed_stats': (
      title: 'Estadísticas detalladas',
      description: 'Las estadísticas detalladas son una función Premium. Actualiza para ver tus métricas.',
      icon: LucideIcons.barChart3,
    ),
    'blur_notifications': (
      title: 'Notificaciones completas',
      description: 'Las notificaciones sin desenfoque son una función Premium. Actualiza para ver toda la información.',
      icon: LucideIcons.bell,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final info = _messages[featureKey] ??
        (
          title: 'Función Premium',
          description: 'Esta función requiere una suscripción Premium.',
          icon: LucideIcons.lock,
        );

    return Container(
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // Lock icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentIndigo.withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Icon(info.icon, size: 32, color: Colors.white),
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                info.title,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Description
              Text(
                info.description,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: colors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),

              // CTA button
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/premium');
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Center(
                    child: Text(
                      'Ver planes',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Close button
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Text(
                  'Cerrar',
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
      ),
    );
  }
}
