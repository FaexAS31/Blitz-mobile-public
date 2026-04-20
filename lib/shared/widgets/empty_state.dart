import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';

/// A beautiful empty state widget with icon, title, subtitle, and optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.iconColor,
    this.iconBackgroundColor,
    this.gradient,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;
  final Color? iconBackgroundColor;
  final LinearGradient? gradient;

  /// Empty state for no friends
  factory EmptyState.noFriends({VoidCallback? onAddFriend}) {
    return EmptyState(
      icon: LucideIcons.users,
      title: 'Aún no tienes amigos',
      subtitle: '¡Agrega amigos para crear grupos y empezar a hacer matches juntos!',
      actionLabel: 'Agregar amigo',
      onAction: onAddFriend,
      iconColor: AppColors.accentIndigo,
      iconBackgroundColor: AppColors.badgeIndigo,
    );
  }

  /// Empty state for no groups
  factory EmptyState.noGroups({VoidCallback? onCreateGroup}) {
    return EmptyState(
      icon: LucideIcons.userPlus,
      title: 'Aún no tienes grupos',
      subtitle: '¡Crea un grupo con tus amigos para empezar a descubrir otros!',
      actionLabel: 'Crear grupo',
      onAction: onCreateGroup,
      iconColor: AppColors.accentCoral,
      iconBackgroundColor: AppColors.badgeCoral,
    );
  }

  /// Empty state for no matches
  factory EmptyState.noMatches({VoidCallback? onStartBlitz}) {
    return EmptyState(
      icon: LucideIcons.heart,
      title: 'Aún no tienes matches',
      subtitle: '¡Empieza a deslizar para encontrar tu próximo match!',
      actionLabel: 'Iniciar Blitz',
      onAction: onStartBlitz,
      iconColor: AppColors.accentCoral,
      iconBackgroundColor: AppColors.badgeCoral,
      gradient: AppColors.primaryGradient,
    );
  }

  /// Empty state for no notifications
  factory EmptyState.noNotifications() {
    return EmptyState(
      icon: LucideIcons.bellOff,
      title: '¡Todo al día!',
      subtitle: 'No tienes notificaciones nuevas. ¡Vuelve más tarde!',
      iconColor: AppColors.accentGreen,
      iconBackgroundColor: AppColors.badgeGreen,
    );
  }

  /// Empty state for no chats
  factory EmptyState.noChats({VoidCallback? onFindMatch}) {
    return EmptyState(
      icon: LucideIcons.messageCircle,
      title: 'Aún no tienes conversaciones',
      subtitle: '¡Haz match con otros grupos para empezar a chatear!',
      actionLabel: 'Buscar matches',
      onAction: onFindMatch,
      iconColor: AppColors.accentIndigo,
      iconBackgroundColor: AppColors.badgeIndigo,
    );
  }

  /// Empty state for no memories
  factory EmptyState.noMemories({VoidCallback? onAddMemory}) {
    return EmptyState(
      icon: LucideIcons.camera,
      title: 'Aún no tienes recuerdos',
      subtitle: '¡Captura tus encuentros y construye una línea de tiempo compartida!',
      actionLabel: 'Agregar recuerdo',
      onAction: onAddMemory,
      iconColor: AppColors.accentIndigo,
      iconBackgroundColor: AppColors.badgeIndigo,
    );
  }

  /// Empty state for search with no results
  factory EmptyState.noSearchResults({String? query}) {
    return EmptyState(
      icon: LucideIcons.searchX,
      title: 'Sin resultados',
      subtitle: query != null
          ? 'No encontramos nada para "$query"'
          : 'Intenta con otro término de búsqueda',
      iconColor: AppColors.textSecondary,
      iconBackgroundColor: AppColors.bgCard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon container with gradient or solid background
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: iconBackgroundColor ?? colors.bgCard,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: iconColor ?? colors.textPlaceholder,
              ),
            ),
            const SizedBox(height: 28),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            // Subtitle
            SizedBox(
              width: 280,
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  height: 1.5,
                  color: colors.textSecondary,
                ),
              ),
            ),

            // Action button
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 28),
              GestureDetector(
                onTap: onAction,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: gradient ?? LinearGradient(
                      colors: [
                        iconColor ?? AppColors.accentCoral,
                        iconColor?.withValues(alpha: 0.8) ?? AppColors.accentCoral.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: (iconColor ?? AppColors.accentCoral).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel!,
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        LucideIcons.arrowRight,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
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
