import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/database/database_service.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/profile_avatar.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../matches/providers/match_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showSettingsMenu(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Builder(builder: (_) {
                final isPremium = ref.watch(isPremiumProvider);
                return _SettingsMenuItem(
                  icon: isPremium ? LucideIcons.crown : LucideIcons.crown,
                  label: isPremium ? 'Suscripción Premium' : 'Mejorar a Premium',
                  iconColor: isPremium ? AppColors.accentIndigo : AppColors.accentCoral,
                  trailing: isPremium
                      ? const Icon(LucideIcons.checkCircle,
                          size: 18, color: AppColors.accentGreen)
                      : null,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/premium');
                  },
                );
              }),
              _SettingsMenuItem(
                icon: LucideIcons.settings,
                label: 'Configuración',
                onTap: () {
                  Navigator.of(ctx).pop();
                  context.push('/settings');
                },
              ),
              _SettingsMenuItem(
                icon: LucideIcons.helpCircle,
                label: 'Ayuda y soporte',
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showHelpDialog(context);
                },
              ),
              Divider(height: 1, color: colors.border),
              _SettingsMenuItem(
                icon: LucideIcons.logOut,
                label: 'Cerrar sesión',
                iconColor: AppColors.accentCoral,
                labelColor: AppColors.accentCoral,
                onTap: () {
                  Navigator.of(ctx).pop();
                  _confirmSignOut(context, ref);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: colors.bgCard,
        title: Text(
          'Ayuda y soporte',
          style: GoogleFonts.bricolageGrotesque(
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Necesitas ayuda? Contáctanos:',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(LucideIcons.mail, size: 16, color: AppColors.accentIndigo),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'support@squadup.app',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentIndigo,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(LucideIcons.info, size: 16, color: colors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  'SquadUp v1.0.0',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cerrar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Cerrar sesión',
          style: GoogleFonts.bricolageGrotesque(
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          '¿Estás seguro de que quieres cerrar sesión?',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancelar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await NotificationService.instance.unregisterToken();
              await DatabaseService.instance.clearAll();
              ref.read(authServiceProvider).signOut();
            },
            child: Text(
              'Cerrar sesión',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshData(WidgetRef ref) async {
    // Invalidate all profile-related providers
    ref.invalidate(currentUserProvider);
    ref.invalidate(currentProfileProvider);
    ref.invalidate(userGroupsProvider);
    ref.invalidate(userMatchesProvider);
    ref.invalidate(subscriptionStatusProvider);

    // Wait for data to reload, ignoring any errors (UI handles them via AsyncValue)
    await Future.wait<void>([
      ref.read(currentUserProvider.future).then((_) {}).catchError((_) {}),
      ref.read(currentProfileProvider.future).then((_) {}).catchError((_) {}),
      ref.read(userGroupsProvider.future).then((_) {}).catchError((_) {}),
      ref.read(userMatchesProvider.future).then((_) {}).catchError((_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final fbUser = ref.watch(authStateProvider).valueOrNull;
    final userAsync = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(currentProfileProvider);
    final groupsAsync = ref.watch(userGroupsProvider);
    final matchesAsync = ref.watch(userMatchesProvider);

    // Check for critical errors (user loading failed)
    final hasUserError = userAsync.hasError;
    final isLoading = userAsync.isLoading && !userAsync.hasValue;

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accentCoral,
          onRefresh: () => _refreshData(ref),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              const SizedBox(height: 12),

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Mi perfil',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showSettingsMenu(context, ref),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(LucideIcons.settings,
                          color: colors.textSecondary, size: 20),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Main content - handle loading and error states
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: ProfileLoadingSkeleton(),
                )
              else if (hasUserError)
                _buildErrorState(ref, userAsync.error)
              else
                _buildProfileContent(
                  context,
                  ref,
                  fbUser,
                  userAsync.valueOrNull,
                  profileAsync,
                  groupsAsync,
                  matchesAsync,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(WidgetRef ref, Object? error) {
    final appError = error != null ? mapError(error) : null;
    final message = appError?.message ?? ErrorMessages.profileLoadFailed;
    final isRecoverable = appError?.isRecoverable ?? true;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: ErrorState(
        message: 'No se pudo cargar el perfil',
        details: message,
        icon: LucideIcons.userX,
        onRetry: isRecoverable ? () => _refreshData(ref) : null,
      ),
    );
  }

  Widget _buildProfileContent(
    BuildContext context,
    WidgetRef ref,
    dynamic fbUser,
    dynamic user,
    AsyncValue profileAsync,
    AsyncValue<List> groupsAsync,
    AsyncValue<List> matchesAsync,
  ) {
    final colors = AppColors.of(context);
    final String displayName = fbUser?.displayName ?? user?.firstName ?? 'Usuario';
    final String email = fbUser?.email ?? '';
    final initials = displayName
        .split(' ')
        .where((String w) => w.isNotEmpty)
        .take(2)
        .map((String w) => w[0].toUpperCase())
        .join();

    final groupCount = groupsAsync.when(
      data: (g) => g.length,
      loading: () => groupsAsync.valueOrNull?.length ?? 0,
      error: (_, _) => 0,
    );

    final matchCount = matchesAsync.when(
      data: (m) => m.length,
      loading: () => matchesAsync.valueOrNull?.length ?? 0,
      error: (_, _) => 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar + identity
        Center(
          child: Column(
            children: [
              ProfileAvatar(
                imageUrl: user?.profilePhoto,
                initials: initials.isNotEmpty ? initials : '?',
                size: 110,
                showEditBadge: true,
                onTap: () => context.push('/profile/edit'),
              ),
              const SizedBox(height: 18),
              Text(
                displayName,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),

              // Badge - dynamic subscription status
              _SubscriptionBadge(),
            ],
          ),
        ),

        const SizedBox(height: 36),

        // Interests section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Mis intereses',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () => context.push('/profile/edit'),
              child: Text(
                'Editar',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentCoral,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildInterestsSection(context, ref, profileAsync),

        const SizedBox(height: 32),

        // Stats
        Text(
          'Mis estadísticas',
          style: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                value: '$matchCount',
                label: 'Matches',
                valueColor: AppColors.accentCoral,
                bgGradient: const [Color(0xFFFEF2F2), Color(0xFFFFFFFF)],
                borderColor: const Color(0x20FF6B6B),
                isLoading: matchesAsync.isLoading && !matchesAsync.hasValue,
                onTap: () => context.go('/matches'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                value: '$groupCount',
                label: 'Grupos',
                valueColor: AppColors.accentIndigo,
                bgGradient: const [Color(0xFFEEF2FF), Color(0xFFFFFFFF)],
                borderColor: const Color(0x206366F1),
                isLoading: groupsAsync.isLoading && !groupsAsync.hasValue,
                onTap: () => context.push('/groups'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                value: '${user?.memoryCount ?? 0}',
                label: 'Recuerdos',
                valueColor: AppColors.accentGreen,
                bgGradient: const [Color(0xFFF0FDF4), Color(0xFFFFFFFF)],
                borderColor: const Color(0x2022C55E),
                onTap: () => context.push('/memories'),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Detailed stats entry
        _DetailedStatsEntry(),

        const SizedBox(height: 28),

        // Upgrade / subscription card
        _PremiumCard(),

        const SizedBox(height: 24),

        // Log out
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () => _confirmSignOut(context, ref),
            icon: const Icon(LucideIcons.logOut, size: 18),
            label: Text(
              'Cerrar sesión',
              style: GoogleFonts.dmSans(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.textSecondary,
              side: BorderSide(color: colors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildInterestsSection(BuildContext context, WidgetRef ref, AsyncValue profileAsync) {
    return profileAsync.when(
      loading: () {
        // Show shimmer while loading
        if (!profileAsync.hasValue) {
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(
              4,
              (i) => ShimmerBox(
                width: 80 + (i * 15).toDouble(),
                height: 36,
                borderRadius: 18,
              ),
            ),
          );
        }
        // Show existing data while refreshing
        return _buildInterestTags(context, profileAsync.valueOrNull);
      },
      error: (error, _) {
        return ErrorState(
          message: 'No se pudieron cargar los intereses',
          onRetry: () {
            ref.invalidate(currentProfileProvider);
          },
          compact: true,
        );
      },
      data: (profile) => _buildInterestTags(context, profile),
    );
  }

  Widget _buildInterestTags(BuildContext context, dynamic profile) {
    final colors = AppColors.of(context);
    final List<dynamic> displayInterests = profile?.interests ?? [];
    if (displayInterests.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.sparkles, color: colors.textSecondary, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'No has seleccionado intereses. Toca Editar para agregar.',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: displayInterests.map<Widget>((name) {
        final emoji = getInterestEmoji(name);
        return _InterestTag('$emoji  $name');
      }).toList(),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionBadge extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final subAsync = ref.watch(subscriptionStatusProvider);

    final sub = subAsync.valueOrNull;
    final isPremium = sub?.isPremium ?? false;
    final isTrialing = sub?.isTrialing ?? false;

    final String label;
    final Color color;
    final Color bgColor;
    final IconData icon;

    if (isPremium) {
      label = 'Premium';
      color = AppColors.accentIndigo;
      bgColor = colors.badgeIndigo;
      icon = LucideIcons.crown;
    } else if (isTrialing) {
      label = 'Trial';
      color = AppColors.accentCoral;
      bgColor = colors.badgeCoral;
      icon = LucideIcons.clock;
    } else {
      label = 'Free';
      color = AppColors.accentGreen;
      bgColor = colors.badgeGreen;
      icon = LucideIcons.star;
    }

    return _Badge(icon: icon, label: label, color: color, bgColor: bgColor);
  }
}

class _InterestTag extends StatelessWidget {
  const _InterestTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        text,
        style: GoogleFonts.dmSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.bgGradient,
    required this.borderColor,
    this.isLoading = false,
    this.onTap,
  });

  final String value;
  final String label;
  final Color valueColor;
  final List<Color> bgGradient;
  final Color borderColor;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final card = Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: bgGradient,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          if (isLoading)
            SizedBox(
              width: 24,
              height: 30,
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            Text(
              value,
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: card,
      );
    }
    return card;
  }
}

class _DetailedStatsEntry extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final isPremium = ref.watch(isPremiumProvider);

    return GestureDetector(
      onTap: () {
        if (isPremium) {
          context.push('/stats');
        } else {
          UpgradePromptSheet.show(context, 'detailed_stats');
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.accentIndigo.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                LucideIcons.barChart3,
                size: 20,
                color: AppColors.accentIndigo,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estadísticas',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isPremium ? 'Ver métricas detalladas' : 'Premium',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (!isPremium)
              const Icon(LucideIcons.lock,
                  size: 16, color: AppColors.accentIndigo),
            const SizedBox(width: 4),
            Icon(LucideIcons.chevronRight,
                size: 20, color: colors.textPlaceholder),
          ],
        ),
      ),
    );
  }
}

class _PremiumCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumProvider);

    if (isPremium) {
      final colors = AppColors.of(context);
      return GestureDetector(
        onTap: () => context.push('/premium'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.accentIndigo.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.accentIndigo.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accentIndigo.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(LucideIcons.crown,
                    color: AppColors.accentIndigo, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Suscripción Premium',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Disfrutando de todas las funciones',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: AppColors.accentGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.checkCircle,
                  color: AppColors.accentGreen, size: 22),
            ],
          ),
        ),
      );
    }

    // Free user — upgrade CTA
    return GestureDetector(
      onTap: () => context.push('/premium'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(46),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(LucideIcons.rocket,
                  color: AppColors.textWhite, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mejorar a Premium',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textWhite,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Más Blitz, matches y funciones',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: Colors.white.withAlpha(200),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight,
                color: AppColors.textWhite, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SettingsMenuItem extends StatelessWidget {
  const _SettingsMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.labelColor,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? labelColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: iconColor ?? colors.textSecondary,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: labelColor ?? colors.textPrimary,
                ),
              ),
            ),
            if (trailing != null) ...[
              trailing!,
              const SizedBox(width: 8),
            ],
            Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: colors.textPlaceholder,
            ),
          ],
        ),
      ),
    );
  }
}
