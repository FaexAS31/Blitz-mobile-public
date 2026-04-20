import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

class _Highlight {
  const _Highlight({required this.icon, required this.text});
  final IconData icon;
  final String text;
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.iconGradient,
    required this.circleGradient,
    required this.circleBorderColor,
    required this.accentColor,
    required this.stepLabel,
    required this.title,
    required this.description,
    required this.highlights,
    required this.dotColor,
    this.buttonLabel = 'Siguiente',
    this.buttonIcon = LucideIcons.arrowRight,
    this.buttonGradient = AppColors.primaryGradient,
    this.showSkip = true,
  });

  final IconData icon;
  final LinearGradient iconGradient;
  final RadialGradient circleGradient;
  final Color circleBorderColor;
  final Color accentColor;
  final String stepLabel;
  final String title;
  final String description;
  final List<_Highlight> highlights;
  final Color dotColor;
  final String buttonLabel;
  final IconData buttonIcon;
  final LinearGradient buttonGradient;
  final bool showSkip;
}

const _pages = [
  _OnboardingPageData(
    icon: LucideIcons.zap,
    iconGradient: LinearGradient(
      colors: [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    circleGradient: RadialGradient(
      colors: [Color(0x30FF6B6B), Color(0x10FF6B6B)],
    ),
    circleBorderColor: Color(0x40FF6B6B),
    accentColor: AppColors.accentCoral,
    stepLabel: 'Paso 1 de 3',
    title: 'Activa Blitz en VIVO',
    description:
        'Pon a tu grupo en modo Blitz para descubrir otros grupos cercanos listos para conocerse ahora.',
    highlights: [
      _Highlight(icon: LucideIcons.radio, text: 'Transmite tu grupo'),
      _Highlight(icon: LucideIcons.mapPin, text: 'Encuentra grupos cerca'),
      _Highlight(icon: LucideIcons.clock, text: 'Sesiones con tiempo límite'),
    ],
    dotColor: AppColors.accentCoral,
  ),
  _OnboardingPageData(
    icon: LucideIcons.heartHandshake,
    iconGradient: LinearGradient(
      colors: [Color(0xFF22C55E), Color(0xFF10B981)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    circleGradient: RadialGradient(
      colors: [Color(0x3022C55E), Color(0x1022C55E)],
    ),
    circleBorderColor: Color(0x4022C55E),
    accentColor: AppColors.accentGreen,
    stepLabel: 'Paso 2 de 3',
    title: 'Haz Match para Conectar',
    description:
        'Cuando ambos grupos se gustan, obtienen un Match. Los Matches son conexiones permanentes que nunca expiran.',
    highlights: [
      _Highlight(icon: LucideIcons.thumbsUp, text: 'Se requiere interés mutuo'),
      _Highlight(icon: LucideIcons.infinity, text: 'Conexiones que no expiran'),
      _Highlight(icon: LucideIcons.messageCircle, text: 'Chat grupal desbloqueado'),
    ],
    dotColor: AppColors.accentGreen,
  ),
  _OnboardingPageData(
    icon: LucideIcons.camera,
    iconGradient: LinearGradient(
      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    circleGradient: RadialGradient(
      colors: [Color(0x306366F1), Color(0x106366F1)],
    ),
    circleBorderColor: Color(0x406366F1),
    accentColor: AppColors.accentIndigo,
    stepLabel: 'Paso 3 de 3',
    title: 'Guarda tus Recuerdos',
    description:
        'Registra tus salidas, agrega fotos y construye una línea de tiempo compartida con cada grupo que conectes.',
    highlights: [
      _Highlight(icon: LucideIcons.image, text: 'Agrega fotos juntos'),
      _Highlight(icon: LucideIcons.calendarDays, text: 'Línea de tiempo compartida'),
      _Highlight(icon: LucideIcons.bookmark, text: 'Revive tus mejores encuentros'),
    ],
    dotColor: AppColors.accentIndigo,
    buttonLabel: 'Comenzar',
    buttonIcon: LucideIcons.rocket,
    buttonGradient: LinearGradient(
      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    showSkip: false,
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  void _finish() {
    context.go('/profile-setup');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with skip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Step badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _pages[_currentPage].stepLabel,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  if (_pages[_currentPage].showSkip)
                    GestureDetector(
                      onTap: _finish,
                      child: Text(
                        'Omitir',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: colors.textPlaceholder,
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, i) => _OnboardingPage(data: _pages[i]),
              ),
            ),

            // Bottom section
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
              child: Column(
                children: [
                  // Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final isActive = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? _pages[_currentPage].dotColor
                              : colors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 28),

                  // CTA button
                  _buildButton(_pages[_currentPage]),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(_OnboardingPageData data) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: data.buttonGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _onNext,
          borderRadius: BorderRadius.circular(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                data.buttonLabel,
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textWhite,
                ),
              ),
              const SizedBox(width: 8),
              Icon(data.buttonIcon, color: AppColors.textWhite, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),

          // Illustration circle
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: data.circleGradient,
              border: Border.all(color: data.circleBorderColor, width: 2),
            ),
            child: ShaderMask(
              shaderCallback: (bounds) =>
                  data.iconGradient.createShader(bounds),
              blendMode: BlendMode.srcIn,
              child: Icon(data.icon, size: 64, color: Colors.white),
            ),
          ),

          const SizedBox(height: 32),

          // Title
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          // Description
          SizedBox(
            width: 300,
            child: Text(
              data.description,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                height: 1.5,
                color: colors.textSecondary,
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Highlights
          ...data.highlights.map(
            (h) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(h.icon, size: 16, color: data.accentColor),
                  const SizedBox(width: 10),
                  Text(
                    h.text,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
        ],
      ),
    );
  }
}
