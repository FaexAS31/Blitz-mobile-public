import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/tutorial_providers.dart';
import '../../core/theme/app_colors.dart';

class _TutorialStep {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const _TutorialStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

const _steps = [
  _TutorialStep(
    title: 'Inicia un Blitz',
    description:
        'Toca el banner de Blitz para conectarte y descubrir otros grupos buscando conocerse ahora mismo.',
    icon: LucideIcons.zap,
    color: AppColors.accentCoral,
  ),
  _TutorialStep(
    title: 'Desliza para descubrir',
    description:
        'Desliza a la derecha para dar like, a la izquierda para pasar. Todo tu grupo vota junto.',
    icon: LucideIcons.heart,
    color: AppColors.accentGreen,
  ),
  _TutorialStep(
    title: 'Tus Matches',
    description:
        'Cuando ambos grupos se gustan, ¡es un match! Revisa tu pestaña de matches para verlos.',
    icon: LucideIcons.sparkles,
    color: AppColors.accentIndigo,
  ),
  _TutorialStep(
    title: 'Heat Map',
    description:
        'Ve las zonas de actividad popular cerca de ti. Descubre dónde se reúnen los grupos para café, deportes y más.',
    icon: LucideIcons.map,
    color: AppColors.accentYellow,
  ),
  _TutorialStep(
    title: 'Chat y Planes',
    description:
        'Chatea con tus matches y planea encuentros. Elige hora, lugar y ¡hazlo realidad!',
    icon: LucideIcons.messageCircle,
    color: AppColors.accentCoral,
  ),
];

class TutorialOverlay extends ConsumerStatefulWidget {
  const TutorialOverlay({super.key});

  @override
  ConsumerState<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends ConsumerState<TutorialOverlay> {
  int _currentStep = 0;

  void _next() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      _dismiss();
    }
  }

  void _dismiss() {
    ref.read(tutorialCompletedProvider.notifier).complete();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final step = _steps[_currentStep];

    return Material(
      color: Colors.black.withAlpha(150),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Card
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Container(
                  key: ValueKey(_currentStep),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: step.color.withAlpha(25),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(step.icon, color: step.color, size: 36),
                      ),
                      const SizedBox(height: 24),

                      // Title
                      Text(
                        step.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Description
                      Text(
                        step.description,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          color: colors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Dot indicators
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _steps.length,
                          (i) => Container(
                            width: i == _currentStep ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i == _currentStep
                                  ? step.color
                                  : step.color.withAlpha(50),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Buttons
                      Row(
                        children: [
                          // Skip
                          Expanded(
                            child: GestureDetector(
                              onTap: _dismiss,
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: colors.border,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    'Saltar',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Next / Finish
                          Expanded(
                            child: GestureDetector(
                              onTap: _next,
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [step.color, step.color.withAlpha(200)],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(
                                    _currentStep == _steps.length - 1
                                        ? 'Comenzar'
                                        : 'Siguiente',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textWhite,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
