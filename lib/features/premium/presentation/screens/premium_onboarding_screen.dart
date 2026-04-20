import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';

const _kOnboardingCompletedKey = 'premium_onboarding_completed';

class PremiumOnboardingScreen extends StatefulWidget {
  const PremiumOnboardingScreen({super.key});

  @override
  State<PremiumOnboardingScreen> createState() =>
      _PremiumOnboardingScreenState();
}

class _PremiumOnboardingScreenState extends State<PremiumOnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  static const _steps = <_OnboardingStep>[
    _OnboardingStep(
      icon: LucideIcons.crown,
      iconColor: AppColors.accentIndigo,
      title: '¡Bienvenido a Premium!',
      description:
          'Has desbloqueado todas las funciones de SquadUp. Veamos lo que puedes hacer ahora.',
    ),
    _OnboardingStep(
      icon: LucideIcons.zap,
      iconColor: AppColors.accentCoral,
      title: 'Blitz sin límites',
      description:
          'Crea todas las sesiones Blitz que quieras. Sin esperar, sin restricciones.',
      ctaLabel: 'Iniciar un Blitz',
      ctaRoute: '/blitz',
    ),
    _OnboardingStep(
      icon: LucideIcons.heartHandshake,
      iconColor: AppColors.accentGreen,
      title: 'Conexiones ilimitadas',
      description:
          'Conecta con todas las personas que quieras en Solo Mode. Sin límites diarios.',
      ctaLabel: 'Explorar grupos',
      ctaRoute: '/home',
    ),
    _OnboardingStep(
      icon: LucideIcons.slidersHorizontal,
      iconColor: AppColors.accentYellow,
      title: 'Filtros avanzados',
      description:
          'Filtra por intereses, distancia y más para encontrar tu match perfecto.',
      ctaLabel: 'Configurar Blitz',
      ctaRoute: '/blitz',
    ),
    _OnboardingStep(
      icon: LucideIcons.mic,
      iconColor: AppColors.accentIndigo,
      title: 'Chat con voz',
      description:
          'Envía mensajes de voz en los chats de grupo para comunicarte más rápido.',
      ctaLabel: 'Ir a Chats',
      ctaRoute: '/chats',
    ),
    _OnboardingStep(
      icon: LucideIcons.map,
      iconColor: AppColors.accentGreen,
      title: 'Heat Map completo',
      description:
          'Accede al mapa de calor detallado con zonas calientes y estadísticas en tiempo real.',
      ctaLabel: 'Ver Heat Map',
      ctaRoute: '/heat-map',
    ),
    _OnboardingStep(
      icon: LucideIcons.barChart3,
      iconColor: AppColors.accentCoral,
      title: 'Estadísticas detalladas',
      description:
          'Conoce tu tasa de match, total de swipes, meetups completados y mucho más.',
      ctaLabel: 'Ver estadísticas',
      ctaRoute: '/stats',
    ),
    _OnboardingStep(
      icon: LucideIcons.headphones,
      iconColor: AppColors.accentIndigo,
      title: 'Soporte prioritario',
      description:
          'Nuestro equipo atenderá tus consultas con prioridad. Estamos aquí para ti.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLastPage => _currentPage == _steps.length - 1;

  void _next() {
    if (_isLastPage) {
      _complete();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previous() {
    if (_currentPage > 0) {
      _controller.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingCompletedKey, true);
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const SizedBox(height: 16),

                // Page view
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _steps.length,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    itemBuilder: (context, index) =>
                        _StepPage(step: _steps[index]),
                  ),
                ),

                // Dot indicators
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _steps.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _currentPage ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _currentPage
                              ? AppColors.accentIndigo
                              : colors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),

                // Navigation buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    children: [
                      // Previous button
                      if (_currentPage > 0)
                        Expanded(
                          child: GestureDetector(
                            onTap: _previous,
                            child: Container(
                              height: 52,
                              decoration: BoxDecoration(
                                color: colors.bgCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: colors.border),
                              ),
                              child: Center(
                                child: Text(
                                  'Anterior',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      const SizedBox(width: 12),
                      // Next / Finish button
                      Expanded(
                        child: GestureDetector(
                          onTap: _next,
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF6366F1),
                                  Color(0xFF8B5CF6),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                _isLastPage
                                    ? 'Empezar a disfrutar'
                                    : 'Siguiente',
                                style: GoogleFonts.dmSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Close button
            Positioned(
              top: 12,
              right: 16,
              child: GestureDetector(
                onTap: _complete,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(LucideIcons.x,
                      size: 20, color: colors.textPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingStep {
  const _OnboardingStep({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    this.ctaLabel,
    this.ctaRoute,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final String? ctaLabel;
  final String? ctaRoute;
}

class _StepPage extends StatelessWidget {
  const _StepPage({required this.step});

  final _OnboardingStep step;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: step.iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(step.icon, size: 48, color: step.iconColor),
          ),
          const SizedBox(height: 32),

          // Title
          Text(
            step.title,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),

          // Description
          Text(
            step.description,
            style: GoogleFonts.dmSans(
              fontSize: 16,
              color: colors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),

          // CTA button (optional)
          if (step.ctaLabel != null && step.ctaRoute != null) ...[
            const SizedBox(height: 28),
            GestureDetector(
              onTap: () => context.push(step.ctaRoute!),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: step.iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      step.ctaLabel!,
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: step.iconColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(LucideIcons.chevronRight,
                        size: 16, color: step.iconColor),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
