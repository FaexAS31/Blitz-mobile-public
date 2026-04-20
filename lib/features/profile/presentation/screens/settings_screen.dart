import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/biometric_providers.dart';
import '../../../../core/providers/feedback_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/providers/theme_providers.dart';
import '../../../../core/providers/tutorial_providers.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_colors.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: [
            const SizedBox(height: 12),

            // Header
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.arrowLeft,
                      color: colors.textSecondary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  'Configuración',
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Subscription section
            _SectionHeader(title: 'Suscripción'),
            const SizedBox(height: 12),
            _SubscriptionSection(),

            const SizedBox(height: 32),

            // Appearance section
            _SectionHeader(title: 'Apariencia'),
            const SizedBox(height: 12),
            _AppearanceSelector(),

            const SizedBox(height: 32),

            // Security section
            _SectionHeader(title: 'Seguridad'),
            const SizedBox(height: 12),
            _BiometricToggle(),

            const SizedBox(height: 32),

            // Feedback section
            _SectionHeader(title: 'Retroalimentación'),
            const SizedBox(height: 12),
            _HapticToggle(),
            const SizedBox(height: 8),
            _SoundToggle(),

            const SizedBox(height: 32),

            // Privacy section
            _SectionHeader(title: 'Privacidad'),
            const SizedBox(height: 12),
            _SettingsItem(
              icon: LucideIcons.ban,
              title: 'Usuarios bloqueados',
              onTap: () => context.push('/settings/blocked'),
            ),

            const SizedBox(height: 32),

            // About section
            _SectionHeader(title: 'Acerca de'),
            const SizedBox(height: 12),
            _SettingsItem(
              icon: LucideIcons.refreshCw,
              title: 'Repetir tutorial',
              onTap: () {
                ref.read(tutorialCompletedProvider.notifier).reset();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'El tutorial se mostrará en tu próxima visita',
                      style: GoogleFonts.dmSans(color: Colors.white),
                    ),
                    backgroundColor: AppColors.accentGreen,
                  ),
                );
              },
            ),
            _SettingsItem(
              icon: LucideIcons.info,
              title: 'Versión de la app',
              subtitle: '1.0.0',
              onTap: null,
            ),
            _SettingsItem(
              icon: LucideIcons.fileText,
              title: 'Términos de servicio',
              onTap: () => context.push('/terms'),
            ),
            _SettingsItem(
              icon: LucideIcons.shield,
              title: 'Política de privacidad',
              onTap: () => context.push('/privacy'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionSection extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SubscriptionSection> createState() => _SubscriptionSectionState();
}

class _SubscriptionSectionState extends ConsumerState<_SubscriptionSection> {
  SubscriptionStatusData? _subscription;
  bool _isLoading = true;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSubscription();
  }

  Future<void> _loadSubscription() async {
    try {
      final api = ref.read(apiClientProvider);
      final status = await api.getSubscriptionStatus();
      if (mounted) {
        setState(() {
          _subscription = status;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cancelSubscription() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final colors = AppColors.of(ctx);
        return AlertDialog(
          backgroundColor: colors.bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Cancelar suscripción',
            style: GoogleFonts.bricolageGrotesque(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          content: Text(
            'Perderás acceso a las funciones Premium al final del período actual.',
            style: GoogleFonts.dmSans(color: colors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Mantener', style: GoogleFonts.dmSans(color: colors.textSecondary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Cancelar', style: GoogleFonts.dmSans(color: AppColors.accentCoral)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _isActionLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.cancelSubscription();
      ref.invalidate(currentUserProvider);
      await _loadSubscription();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Suscripción cancelada al final del período', style: GoogleFonts.dmSans(color: Colors.white)),
            backgroundColor: AppColors.accentGreen,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cancelar', style: GoogleFonts.dmSans(color: Colors.white)),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _reactivateSubscription() async {
    setState(() => _isActionLoading = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.reactivateSubscription();
      ref.invalidate(currentUserProvider);
      await _loadSubscription();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Suscripción reactivada', style: GoogleFonts.dmSans(color: Colors.white)),
            backgroundColor: AppColors.accentGreen,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al reactivar', style: GoogleFonts.dmSans(color: Colors.white)),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  String _formatDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isPremium = ref.watch(isPremiumProvider);

    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final sub = _subscription;
    final isCancelling = sub?.cancelAtPeriodEnd == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Plan indicator
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isPremium
                      ? AppColors.accentIndigo.withValues(alpha: 0.1)
                      : colors.textPlaceholder.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isPremium ? LucideIcons.crown : LucideIcons.star,
                  color: isPremium ? AppColors.accentIndigo : colors.textSecondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPremium ? 'Plan Premium' : 'Plan Gratis',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (isPremium && sub?.currentPeriodEnd != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        isCancelling
                            ? 'Termina el ${_formatDate(sub!.currentPeriodEnd!)}'
                            : 'Renueva el ${_formatDate(sub!.currentPeriodEnd!)}',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: isCancelling ? AppColors.accentCoral : colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // Warning banner for pending cancellation
          if (isPremium && isCancelling) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.alertTriangle, size: 16, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tu Premium termina el ${_formatDate(sub!.currentPeriodEnd!)}. Después pasarás al plan Gratis.',
                      style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFFF59E0B)),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Action button
          if (isPremium && isCancelling)
            // Reactivate button
            GestureDetector(
              onTap: _isActionLoading ? null : _reactivateSubscription,
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Center(
                  child: _isActionLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          'Reactivar suscripción',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            )
          else if (isPremium && !isCancelling)
            // Cancel button
            GestureDetector(
              onTap: _isActionLoading ? null : _cancelSubscription,
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: colors.border),
                ),
                child: Center(
                  child: _isActionLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Cancelar suscripción',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: colors.textSecondary,
                          ),
                        ),
                ),
              ),
            )
          else
            // Upgrade CTA
            GestureDetector(
              onTap: () => context.push('/premium'),
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Center(
                  child: Text(
                    'Actualizar a Premium',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Text(
      title,
      style: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: colors.textSecondary,
      ),
    );
  }
}

class _BiometricToggle extends ConsumerStatefulWidget {
  @override
  ConsumerState<_BiometricToggle> createState() => _BiometricToggleState();
}

class _BiometricToggleState extends ConsumerState<_BiometricToggle> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final biometricAvailable = ref.watch(biometricAvailableProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final biometricTypeName = ref.watch(biometricTypeNameProvider);

    return biometricAvailable.when(
      loading: () => _buildLoading(),
      error: (_, _) => const SizedBox.shrink(),
      data: (isAvailable) {
        if (!isAvailable) {
          return _buildUnavailable();
        }

        final typeName = biometricTypeName.valueOrNull ?? 'Biometrics';
        final isEnabled = biometricEnabled.valueOrNull ?? false;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accentCoral.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  typeName == 'Face ID' ? LucideIcons.scan : LucideIcons.fingerprint,
                  color: AppColors.accentCoral,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      typeName,
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isEnabled
                          ? 'Desbloquear con $typeName'
                          : 'Protege tu app con $typeName',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isSaving)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Switch.adaptive(
                  value: isEnabled,
                  activeTrackColor: AppColors.accentCoral,
                  onChanged: (value) => _toggleBiometric(value),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoading() {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildUnavailable() {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.textPlaceholder.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              LucideIcons.lock,
              color: colors.textPlaceholder,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inicio biométrico',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'No disponible en este dispositivo',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textPlaceholder,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleBiometric(bool enable) async {
    setState(() => _isSaving = true);

    final service = ref.read(biometricServiceProvider);

    if (enable) {
      // Verify biometrics before enabling
      final success = await service.authenticate(
        reason: 'Verifica tu identidad para activar el inicio biométrico',
      );
      if (!success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Autenticación fallida. Intenta de nuevo.',
                style: GoogleFonts.dmSans(),
              ),
              backgroundColor: AppColors.accentCoral,
            ),
          );
        }
        setState(() => _isSaving = false);
        return;
      }
    }

    await service.setBiometricEnabled(enable);

    // Re-lock if enabling (so it prompts on next app open)
    if (enable) {
      ref.read(biometricLockProvider.notifier).lock();
    }

    // Refresh providers
    ref.invalidate(biometricEnabledProvider);

    setState(() => _isSaving = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enable ? 'Inicio biométrico activado' : 'Inicio biométrico desactivado',
            style: GoogleFonts.dmSans(),
          ),
          backgroundColor: AppColors.accentGreen,
        ),
      );
    }
  }
}

class _HapticToggle extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final isEnabled = ref.watch(hapticEnabledProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accentIndigo.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              LucideIcons.vibrate,
              color: AppColors.accentIndigo,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vibración',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Vibración al interactuar',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isEnabled,
            activeTrackColor: AppColors.accentIndigo,
            onChanged: (value) {
              ref.read(hapticEnabledProvider.notifier).setEnabled(value);
              if (value) {
                HapticService.medium();
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SoundToggle extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final isEnabled = ref.watch(soundEnabledProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accentGreen.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isEnabled ? LucideIcons.volume2 : LucideIcons.volumeX,
              color: AppColors.accentGreen,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Efectos de sonido',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Audio al realizar acciones',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isEnabled,
            activeTrackColor: AppColors.accentGreen,
            onChanged: (value) {
              ref.read(soundEnabledProvider.notifier).setEnabled(value);
              HapticService.selection();
            },
          ),
        ],
      ),
    );
  }
}

class _AppearanceSelector extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final currentMode = ref.watch(themeModeProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accentIndigo.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              LucideIcons.sun,
              color: AppColors.accentIndigo,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tema',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _ThemeChip(
                      label: 'Sistema',
                      isSelected: currentMode == ThemeMode.system,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(ThemeMode.system),
                    ),
                    const SizedBox(width: 8),
                    _ThemeChip(
                      label: 'Claro',
                      isSelected: currentMode == ThemeMode.light,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(ThemeMode.light),
                    ),
                    const SizedBox(width: 8),
                    _ThemeChip(
                      label: 'Oscuro',
                      isSelected: currentMode == ThemeMode.dark,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(ThemeMode.dark),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.accentIndigo
                : colors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? AppColors.textWhite
                : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  const _SettingsItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: colors.textSecondary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              )
            else if (onTap != null)
              Icon(
                LucideIcons.chevronRight,
                color: colors.textPlaceholder,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
