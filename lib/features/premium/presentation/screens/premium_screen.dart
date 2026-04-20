import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';

/// Premium upgrade screen showing subscription plans.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool _isLoading = false;
  bool _isReactivating = false;
  SubscriptionStatusData? _subscription;
  bool _isFetching = true;

  @override
  void initState() {
    super.initState();
    _fetchSubscription();
  }

  Future<void> _fetchSubscription() async {
    try {
      final api = ref.read(apiClientProvider);
      final status = await api.getSubscriptionStatus();
      if (mounted) {
        setState(() {
          _subscription = status;
          _isFetching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isFetching = false);
    }
  }

  Future<void> _startCheckout() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final apiClient = ref.read(apiClientProvider);
      final result = await apiClient.createCheckoutSession(
        successUrl: 'squadup://subscription/success',
        cancelUrl: 'squadup://subscription/cancel',
      );

      final uri = Uri.parse(result.checkoutUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No se pudo abrir el checkout',
                style: GoogleFonts.dmSans(color: Colors.white),
              ),
              backgroundColor: AppColors.accentCoral,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al iniciar el pago. Inténtalo de nuevo.',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _reactivate() async {
    if (_isReactivating) return;
    setState(() => _isReactivating = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.reactivateSubscription();
      ref.invalidate(currentUserProvider);
      await _fetchSubscription();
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
      if (mounted) setState(() => _isReactivating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isPremium = ref.watch(isPremiumProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, isPremium),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildHeroSection(isPremium),
                    if (isPremium) _buildStatusBanner(),
                    _buildPlansSection(context, isPremium),
                    _buildBottomSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isPremium) {
    final colors = AppColors.of(context);

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Icon(
              LucideIcons.x,
              size: 24,
              color: colors.textSecondary,
            ),
          ),
          Text(
            isPremium ? 'Tu Plan' : 'Premium',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }

  Widget _buildHeroSection(bool isPremium) {
    final colors = AppColors.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accentIndigo.withValues(alpha: 0.1),
            colors.bgPage,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(36),
            ),
            child: const Icon(
              LucideIcons.crown,
              size: 36,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isPremium
                ? 'Eres Premium'
                : 'Desbloquea SquadUp Premium',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 300,
            child: Text(
              isPremium
                  ? 'Estás disfrutando de todas las funciones de SquadUp.'
                  : 'Más matches, Heat Map detallado y sesiones Blitz ilimitadas.',
              style: GoogleFonts.dmSans(
                fontSize: 15,
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner() {
    final sub = _subscription;
    if (sub == null || _isFetching) return const SizedBox.shrink();

    final isCancelling = sub.cancelAtPeriodEnd;

    if (isCancelling && sub.currentPeriodEnd != null) {
      final dateStr = _formatDate(sub.currentPeriodEnd!);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(LucideIcons.alertTriangle, size: 18, color: Color(0xFFF59E0B)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tu Premium termina el $dateStr. Después pasarás al plan Gratis.',
                  style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFFF59E0B)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (sub.currentPeriodEnd != null) {
      final dateStr = _formatDate(sub.currentPeriodEnd!);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.accentGreen.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accentGreen.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(LucideIcons.shieldCheck, size: 18, color: AppColors.accentGreen),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Suscripción activa \u2022 Renueva el $dateStr',
                  style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.accentGreen),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  String _formatDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  Widget _buildPlansSection(BuildContext context, bool isPremium) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          _buildFreePlanCard(isPremium),
          const SizedBox(height: 12),
          _buildPremiumPlanCard(context, isPremium),
        ],
      ),
    );
  }

  Widget _buildFreePlanCard(bool isPremium) {
    final colors = AppColors.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Column(
            children: [
              Text(
                'Gratis',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '\$0',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              Text(
                'para siempre',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildFeatureRow(LucideIcons.check, '3 sesiones Blitz por semana', true),
          _buildFeatureRow(LucideIcons.check, 'Heat Map básico', true),
          _buildFeatureRow(LucideIcons.check, 'Chat grupal', true),
          _buildFeatureRow(LucideIcons.x, 'Blitz ilimitados', false),
          _buildFeatureRow(LucideIcons.x, 'Analíticas Premium', false),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              color: !isPremium ? AppColors.accentGreen.withValues(alpha: 0.1) : colors.bgCard,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(
              child: Text(
                !isPremium ? 'Tu plan actual' : 'Plan Gratis',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: !isPremium ? AppColors.accentGreen : colors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumPlanCard(BuildContext context, bool isPremium) {
    final colors = AppColors.of(context);
    final isCancelling = _subscription?.cancelAtPeriodEnd == true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accentIndigo.withValues(alpha: 0.15),
            colors.bgPage,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accentIndigo, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.accentIndigo,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'RECOMENDADO',
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Column(
            children: [
              Text(
                'Premium',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$0.99',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentIndigo,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 4),
                    child: Text(
                      '/mes',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildFeatureRow(LucideIcons.check, 'Sesiones Blitz ilimitadas', true, isPremium: true),
          _buildFeatureRow(LucideIcons.check, 'Analíticas avanzadas del Heat Map', true, isPremium: true),
          _buildFeatureRow(LucideIcons.check, 'Matching prioritario', true, isPremium: true),
          _buildFeatureRow(LucideIcons.check, 'Chat de voz', true, isPremium: true),
          _buildFeatureRow(LucideIcons.check, 'Filtros avanzados', true, isPremium: true),
          const SizedBox(height: 16),
          _buildPremiumCta(isPremium, isCancelling, colors),
        ],
      ),
    );
  }

  Widget _buildPremiumCta(bool isPremium, bool isCancelling, AppColorSet colors) {
    // Already premium and active
    if (isPremium && !isCancelling) {
      return Container(
        width: double.infinity,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.accentGreen.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Center(
          child: Text(
            'Tu plan actual',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.accentGreen,
            ),
          ),
        ),
      );
    }

    // Premium but cancelling
    if (isPremium && isCancelling) {
      return GestureDetector(
        onTap: _isReactivating ? null : _reactivate,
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
            child: _isReactivating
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
      );
    }

    // Free user
    return GestureDetector(
      onTap: _isLoading ? null : _startCheckout,
      child: Container(
        width: double.infinity,
        height: 44,
        decoration: BoxDecoration(
          gradient: _isLoading
              ? null
              : const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                ),
          color: _isLoading ? colors.bgCard : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accentIndigo,
                  ),
                )
              : Text(
                  'Iniciar prueba gratis',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text, bool included, {bool isPremium = false}) {
    final colors = AppColors.of(context);
    final color = included
        ? (isPremium ? AppColors.accentIndigo : AppColors.accentGreen)
        : colors.textPlaceholder;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: included ? colors.textPrimary : colors.textPlaceholder,
                decoration: included ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSection() {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                LucideIcons.shieldCheck,
                size: 20,
                color: AppColors.accentGreen,
              ),
              const SizedBox(width: 8),
              Text(
                '7 días gratis \u2022 Cancela cuando quieras',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 280,
            child: Text(
              'Al suscribirte, aceptas nuestros Términos y Política de Privacidad.',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: colors.textPlaceholder,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
