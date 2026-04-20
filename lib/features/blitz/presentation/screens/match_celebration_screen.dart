import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../matches/providers/match_providers.dart';

/// Celebration screen shown when a match is created.
class MatchCelebrationScreen extends ConsumerStatefulWidget {
  const MatchCelebrationScreen({
    super.key,
    required this.matchId,
  });

  final int matchId;

  @override
  ConsumerState<MatchCelebrationScreen> createState() => _MatchCelebrationScreenState();
}

class _MatchCelebrationScreenState extends ConsumerState<MatchCelebrationScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _confettiController;
  late Animation<double> _pulseAnimation;
  late List<_ConfettiPiece> _confettiPieces;

  @override
  void initState() {
    super.initState();

    // Pulse animation for heart
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Confetti animation
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward();

    // Generate confetti pieces
    final random = math.Random();
    _confettiPieces = List.generate(30, (index) {
      return _ConfettiPiece(
        x: random.nextDouble(),
        speed: 0.3 + random.nextDouble() * 0.7,
        size: 6 + random.nextDouble() * 8,
        rotation: random.nextDouble() * math.pi * 2,
        color: [
          AppColors.accentCoral,
          AppColors.accentGreen,
          AppColors.accentIndigo,
          AppColors.accentYellow,
        ][random.nextInt(4)],
      );
    });

    // Trigger match celebration feedback
    _triggerMatchFeedback();
  }

  void _triggerMatchFeedback() {
    // Strong haptic feedback for match celebration
    HapticService.match();
    // Play match sound
    SoundService().playMatch();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enrichedMatchAsync = ref.watch(enrichedMatchDetailProvider(widget.matchId));

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: Stack(
        children: [
          // Confetti overlay
          AnimatedBuilder(
            animation: _confettiController,
            builder: (context, child) {
              return CustomPaint(
                painter: _ConfettiPainter(
                  pieces: _confettiPieces,
                  progress: _confettiController.value,
                ),
                size: MediaQuery.of(context).size,
              );
            },
          ),

          // Close button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 16,
            child: GestureDetector(
              onTap: () => context.go('/blitz'),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.bgCard.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.x, size: 20, color: colors.textPrimary),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: enrichedMatchAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.accentCoral),
              ),
              error: (_, _) => _buildError(),
              data: (enrichedMatch) {
                if (enrichedMatch == null) {
                  return _buildError();
                }
                return _buildContent(enrichedMatch);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(EnrichedMatch enrichedMatch) {
    final colors = AppColors.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),

          // "It's a Match!" header
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppColors.gradientStart, AppColors.gradientEnd],
            ).createShader(bounds),
            child: Text(
              '¡Es un Match!',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '¡A ambos grupos les gustó el otro!',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              color: colors.textSecondary,
            ),
          ),

          const SizedBox(height: 40),

          // Group avatars with heart
          _buildGroupsDisplay(enrichedMatch),

          const SizedBox(height: 32),

          // Common interests
          if (enrichedMatch.commonInterests.isNotEmpty) ...[
            Text(
              'Intereses en Común',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: enrichedMatch.commonInterests.take(5).map((interest) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.badgeGreen,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.sparkles,
                        size: 14,
                        color: AppColors.accentGreen,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        interest,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.accentGreen,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
          ],

          // Action buttons
          _buildActionButtons(enrichedMatch),
        ],
      ),
    );
  }

  /// Extract chat ID from chat URL (e.g., ".../chats/123/" -> 123)
  int? _extractChatId(String? chatUrl) {
    if (chatUrl == null || chatUrl.isEmpty) return null;
    final match = RegExp(r'/chats/(\d+)/?').firstMatch(chatUrl);
    if (match != null && match.groupCount >= 1) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }

  Widget _buildGroupsDisplay(EnrichedMatch enrichedMatch) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Group 1
        _buildGroupAvatar(
          enrichedMatch.group1?.groupName ?? 'Grupo 1',
          const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),

        const SizedBox(width: 16),

        // Animated heart
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentCoral.withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  LucideIcons.heart,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            );
          },
        ),

        const SizedBox(width: 16),

        // Group 2
        _buildGroupAvatar(
          enrichedMatch.group2?.groupName ?? 'Grupo 2',
          const [Color(0xFF22C55E), Color(0xFF10B981)],
        ),
      ],
    );
  }

  Widget _buildGroupAvatar(String name, List<Color> colors) {
    final appColors = AppColors.of(context);

    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(color: appColors.bgPage, width: 3),
            boxShadow: [
              BoxShadow(
                color: colors[0].withValues(alpha: 0.3),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Center(
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 100,
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: appColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(EnrichedMatch enrichedMatch) {
    final colors = AppColors.of(context);
    final chatId = _extractChatId(enrichedMatch.match.chat);

    return Column(
      children: [
        // Primary: Abrir Chat (navigates to chat)
        GestureDetector(
          onTap: () {
            if (chatId != null) {
              context.go('/chats/$chatId');
            } else {
              context.go('/chats');
            }
          },
          child: Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gradientStart, AppColors.gradientEnd],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentCoral.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.messageCircle,
                    size: 22,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Abrir Chat',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Secondary: Ver Match
        GestureDetector(
          onTap: () => context.go('/matches/${widget.matchId}'),
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.eye,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Ver Match',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Tertiary: Seguir jugando
        GestureDetector(
          onTap: () => context.go('/blitz'),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.zap, size: 16, color: AppColors.accentIndigo),
                  const SizedBox(width: 6),
                  Text(
                    'Seguir jugando',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.accentIndigo,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    final colors = AppColors.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            LucideIcons.alertCircle,
            size: 48,
            color: AppColors.accentCoral,
          ),
          const SizedBox(height: 16),
          Text(
            'No se pudo cargar el match',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => context.go('/blitz'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.accentCoral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Volver',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Confetti piece data
class _ConfettiPiece {
  final double x;
  final double speed;
  final double size;
  final double rotation;
  final Color color;

  _ConfettiPiece({
    required this.x,
    required this.speed,
    required this.size,
    required this.rotation,
    required this.color,
  });
}

// Custom painter for confetti
class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiPiece> pieces;
  final double progress;

  _ConfettiPainter({required this.pieces, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final piece in pieces) {
      final paint = Paint()..color = piece.color.withValues(alpha: 1 - progress);
      final y = -50 + (size.height + 100) * progress * piece.speed;
      final x = piece.x * size.width;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(piece.rotation + progress * math.pi * 4);

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: piece.size,
        height: piece.size * 0.6,
      );
      canvas.drawRect(rect, paint);

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
