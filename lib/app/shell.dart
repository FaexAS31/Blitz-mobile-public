import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../core/providers/app_providers.dart';
import '../core/theme/app_colors.dart';
import '../features/chat/providers/chat_providers.dart';
import '../shared/widgets/live_blitz_banner.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);

    return Scaffold(
      body: Stack(
        children: [
          navigationShell,
          LiveBlitzBanner(
            currentTabIndex: navigationShell.currentIndex,
            onNavigateToBlitz: () => navigationShell.goBranch(2),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.bgPage,
          border: Border(
            top: BorderSide(color: colors.borderSubtle),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _TabItem(
              icon: LucideIcons.home,
              label: 'Inicio',
              isActive: navigationShell.currentIndex == 0,
              onTap: () => navigationShell.goBranch(0),
              badgeCount: ref.watch(unreadNotificationCountProvider) +
                  ref.watch(totalUnreadMessagesProvider),
            ),
            _TabItem(
              icon: LucideIcons.heart,
              label: 'Matches',
              isActive: navigationShell.currentIndex == 1,
              onTap: () => navigationShell.goBranch(1),
            ),
            _BlitzTabItem(
              isActive: navigationShell.currentIndex == 2,
              onTap: () => navigationShell.goBranch(2),
            ),
            _TabItem(
              icon: LucideIcons.map,
              label: 'Heat Map',
              isActive: navigationShell.currentIndex == 3,
              onTap: () => navigationShell.goBranch(3),
            ),
            _TabItem(
              icon: LucideIcons.user,
              label: 'Perfil',
              isActive: navigationShell.currentIndex == 4,
              onTap: () => navigationShell.goBranch(4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Special center Blitz tab with gradient styling.
class _BlitzTabItem extends StatelessWidget {
  const _BlitzTabItem({
    required this.isActive,
    required this.onTap,
  });

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gradientStart, AppColors.gradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: AppColors.accentCoral.withAlpha(80),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: AppColors.accentCoral.withAlpha(40),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: const Icon(
              LucideIcons.zap,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Blitz',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: AppColors.accentCoral,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final inactiveColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF6B7280)
        : const Color(0xFFD1D5DB);
    final color = isActive ? AppColors.accentCoral : inactiveColor;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: color, size: 24),
              if (badgeCount > 0)
                Positioned(
                  top: -4,
                  right: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.accentCoral,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.of(context).bgPage,
                        width: 1.5,
                      ),
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Center(
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: GoogleFonts.dmSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
