import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';

/// Screen shown after successful subscription checkout.
class SubscriptionSuccessScreen extends ConsumerStatefulWidget {
  const SubscriptionSuccessScreen({super.key});

  @override
  ConsumerState<SubscriptionSuccessScreen> createState() =>
      _SubscriptionSuccessScreenState();
}

class _SubscriptionSuccessScreenState
    extends ConsumerState<SubscriptionSuccessScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  Timer? _pollTimer;
  int _pollAttempts = 0;
  static const _maxPollAttempts = 10;
  bool _premiumConfirmed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    // Start polling for premium status
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startPolling();
    });
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      _pollAttempts++;

      // Force-refetch the current user from the API and await the result
      // before checking premium status. `invalidate` alone is async and would
      // race with the immediate `read` below.
      try {
        final user = await ref.refresh(currentUserProvider.future);
        if (user?.isPremium ?? false) {
          _pollTimer?.cancel();
          // Invalidate every provider that gates behavior on plan features so
          // the rest of the app picks up the new entitlements without a
          // restart.
          ref.invalidate(planFeaturesProvider);
          ref.invalidate(isPremiumProvider);
          if (mounted) {
            setState(() => _premiumConfirmed = true);
          }
          return;
        }
      } catch (_) {
        // Network hiccup — keep polling until max attempts.
      }

      if (_pollAttempts >= _maxPollAttempts) {
        _pollTimer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isPremium = ref.watch(isPremiumProvider);
    final confirmed = _premiumConfirmed || isPremium;

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // Success animation
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: 120,
                      height: 120,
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
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        LucideIcons.crown,
                        size: 56,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Title
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      '¡Bienvenido a Premium!',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Subtitle with polling status
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      children: [
                        Text(
                          'Tu prueba gratuita de 7 días ha comenzado.\n¡Disfruta de todas las funciones Premium!',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            color: colors.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (!confirmed && _pollAttempts < _maxPollAttempts) ...[
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Activando tu suscripción...',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (confirmed) ...[
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(LucideIcons.checkCircle, size: 16, color: AppColors.accentGreen),
                              const SizedBox(width: 6),
                              Text(
                                'Suscripción activa',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentGreen,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Features unlocked
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ahora desbloqueado',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildFeatureRow(LucideIcons.infinity, 'Sesiones Blitz ilimitadas'),
                          _buildFeatureRow(LucideIcons.mapPin, 'Analíticas avanzadas del Heat Map'),
                          _buildFeatureRow(LucideIcons.zap, 'Matching prioritario'),
                          _buildFeatureRow(LucideIcons.mic, 'Chat de voz'),
                          _buildFeatureRow(LucideIcons.slidersHorizontal, 'Filtros avanzados'),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Continue button
                  GestureDetector(
                    onTap: () {
                      ref.invalidate(currentUserProvider);
                      ref.invalidate(planFeaturesProvider);
                      ref.invalidate(isPremiumProvider);
                      context.go('/premium/onboarding');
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
                          'Empezar',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Puedes cancelar en cualquier momento desde Ajustes.',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: colors.textPlaceholder,
                    ),
                  ),
                ],
              ),
            ),
            // Close button
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () {
                  ref.invalidate(currentUserProvider);
                  ref.invalidate(planFeaturesProvider);
                  ref.invalidate(isPremiumProvider);
                  context.go('/home');
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(LucideIcons.x, size: 20, color: colors.textPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.accentIndigo.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 16,
              color: AppColors.accentIndigo,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                color: colors.textPrimary,
              ),
            ),
          ),
          Icon(
            LucideIcons.check,
            size: 18,
            color: AppColors.accentGreen,
          ),
        ],
      ),
    );
  }
}
