import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../providers/solo_providers.dart';

/// Celebration screen shown after a Solo Mode mutual match.
class SoloMatchCelebrationScreen extends ConsumerStatefulWidget {
  const SoloMatchCelebrationScreen({super.key});

  @override
  ConsumerState<SoloMatchCelebrationScreen> createState() =>
      _SoloMatchCelebrationScreenState();
}

class _SoloMatchCelebrationScreenState
    extends ConsumerState<SoloMatchCelebrationScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _confettiController;
  late Animation<double> _pulseAnimation;
  late List<_ConfettiPiece> _confettiPieces;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward();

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

    HapticService.match();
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
    final matchedUser = ref.watch(recentSoloMatchUserProvider);

    if (matchedUser == null) {
      return Scaffold(
        backgroundColor: colors.bgPage,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(LucideIcons.arrowLeft,
                          color: colors.textPrimary, size: 20),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Icon(LucideIcons.alertCircle,
                  size: 40, color: colors.textPlaceholder),
              const SizedBox(height: 12),
              Text(
                'No se pudo cargar el match',
                style: GoogleFonts.dmSans(color: colors.textSecondary),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => context.pop(),
                child: Text(
                  'Volver',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentIndigo,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    }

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

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // "Nueva conexión" header
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        AppColors.accentIndigo,
                        AppColors.accentGreen,
                      ],
                    ).createShader(bounds),
                    child: Text(
                      '¡Nueva conexión!',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Tú y ${matchedUser.firstName.isNotEmpty ? matchedUser.firstName : 'tu nueva amistad'} ahora pueden platicar y coordinar un Blitz juntos.',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      color: colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 40),

                  // User photos side by side with heart
                  _buildUsersDisplay(matchedUser, colors),

                  const SizedBox(height: 32),

                  // Common interests
                  if (matchedUser.commonInterests.isNotEmpty) ...[
                    Text(
                      'Intereses en común',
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
                      children: matchedUser.commonInterests
                          .take(5)
                          .map((interest) {
                        final emoji = getInterestEmoji(interest);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colors.badgeGreen,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(emoji, style: const TextStyle(fontSize: 14)),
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
                  _buildActionButtons(matchedUser, colors),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersDisplay(dynamic matchedUser, AppColorSet colors) {
    final currentUser = ref.watch(currentUserProvider);
    final currentName = currentUser.whenOrNull(
          data: (u) => u?.firstName ?? 'Tú',
        ) ??
        'Tú';
    final currentPhoto = currentUser.whenOrNull(
      data: (u) => u?.profilePhoto,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Current user
        _buildUserAvatar(
          currentName,
          currentPhoto,
          const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          colors,
        ),
        const SizedBox(width: 16),

        // Animated connection icon (HeartHandshake = canonical Solo Mode)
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
                    colors: [AppColors.accentIndigo, AppColors.accentGreen],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentIndigo.withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  LucideIcons.heartHandshake,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            );
          },
        ),

        const SizedBox(width: 16),

        // Matched user
        _buildUserAvatar(
          matchedUser.firstName,
          matchedUser.profilePhoto,
          const [Color(0xFF22C55E), Color(0xFF10B981)],
          colors,
        ),
      ],
    );
  }

  Widget _buildUserAvatar(
    String name,
    String? photoUrl,
    List<Color> gradientColors,
    AppColorSet colors,
  ) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(color: colors.bgPage, width: 3),
            boxShadow: [
              BoxShadow(
                color: gradientColors[0].withValues(alpha: 0.3),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          clipBehavior: Clip.hardEdge,
          child: photoUrl != null && photoUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => const Center(child: CircularProgressIndicator()),
                  errorWidget: (_, _, _) => Center(
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              : Center(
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
              color: colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(dynamic matchedUser, AppColorSet colors) {
    final chatId = ref.watch(activeSoloMatchChatIdProvider);
    final soloMatchId = ref.watch(activeSoloMatchIdProvider);
    final title = matchedUser.firstName?.toString() ?? '';

    void openChat() {
      if (chatId == null) {
        context.go('/chats');
        return;
      }
      final params = <String, String>{'isSolo': 'true'};
      if (title.isNotEmpty) params['title'] = title;
      if (soloMatchId != null) params['soloMatchId'] = '$soloMatchId';
      final qs = Uri(queryParameters: params).query;
      context.push('/chat/$chatId?$qs');
    }

    return Column(
      children: [
        // Primary: Send message — navigate directly to the match's chat
        GestureDetector(
          onTap: openChat,
          child: Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accentIndigo, AppColors.accentGreen],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentIndigo.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.messageCircle, size: 22, color: Colors.white),
                  const SizedBox(width: 10),
                  Text(
                    'Enviar mensaje',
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

        // Secondary: Keep Swiping
        GestureDetector(
          onTap: () => context.pop(),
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
                    LucideIcons.arrowRight,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Seguir buscando',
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
      ],
    );
  }
}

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
