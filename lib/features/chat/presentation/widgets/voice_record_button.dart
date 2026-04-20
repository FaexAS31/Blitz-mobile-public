import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/services/audio_recording_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_colors.dart';

/// Result of a voice recording.
class VoiceRecordingResult {
  final String filePath;
  final int durationSeconds;

  const VoiceRecordingResult({
    required this.filePath,
    required this.durationSeconds,
  });
}

/// A hold-to-record voice message button.
///
/// Press and hold to record, release to send.
/// Slide left to cancel.
class VoiceRecordButton extends StatefulWidget {
  const VoiceRecordButton({
    super.key,
    required this.onRecordingComplete,
    this.onRecordingStateChange,
    this.maxDurationSeconds = 60,
    this.enabled = true,
  });

  final void Function(VoiceRecordingResult result) onRecordingComplete;
  final ValueChanged<bool>? onRecordingStateChange;
  final int maxDurationSeconds;
  final bool enabled;

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton>
    with SingleTickerProviderStateMixin {
  final _audioService = AudioRecordingService();

  bool _isRecording = false;
  bool _isCancelling = false;
  Duration _duration = Duration.zero;
  double _amplitude = 0.0;
  double _slideOffset = 0.0;

  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<double>? _amplitudeSub;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _durationSub?.cancel();
    _amplitudeSub?.cancel();
    _audioService.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (!widget.enabled) return;

    // Check permission first
    final hasPermission = await _audioService.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Se requiere permiso de micrófono para mensajes de voz',
              style: GoogleFonts.dmSans(color: AppColors.textWhite),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
      return;
    }

    // Haptic and sound feedback
    HapticService.recordStart();
    SoundService().playRecordStart();

    setState(() {
      _isRecording = true;
      _isCancelling = false;
      _duration = Duration.zero;
      _slideOffset = 0.0;
    });
    widget.onRecordingStateChange?.call(true);

    // Start pulse animation
    _pulseController.repeat(reverse: true);

    // Subscribe to updates
    _durationSub = _audioService.durationStream.listen((duration) {
      if (mounted) {
        setState(() => _duration = duration);

        // Auto-stop at max duration
        if (duration.inSeconds >= widget.maxDurationSeconds) {
          _stopRecording();
        }
      }
    });

    _amplitudeSub = _audioService.amplitudeStream.listen((amplitude) {
      if (mounted) {
        setState(() => _amplitude = amplitude);
      }
    });

    try {
      await _audioService.startRecording();
    } catch (e) {
      _cancelRecording();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo iniciar la grabación',
              style: GoogleFonts.dmSans(color: AppColors.textWhite),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;

    _pulseController.stop();
    _durationSub?.cancel();
    _amplitudeSub?.cancel();

    final result = await _audioService.stopRecording();

    setState(() {
      _isRecording = false;
      _amplitude = 0.0;
    });
    widget.onRecordingStateChange?.call(false);

    if (result != null && !_isCancelling) {
      // Haptic and sound feedback
      HapticService.recordStop();
      SoundService().playRecordStop();

      widget.onRecordingComplete(VoiceRecordingResult(
        filePath: result.filePath,
        durationSeconds: result.duration.inSeconds,
      ));
    }
  }

  Future<void> _cancelRecording() async {
    if (!_isRecording) return;

    _pulseController.stop();
    _durationSub?.cancel();
    _amplitudeSub?.cancel();

    setState(() {
      _isCancelling = true;
    });

    await _audioService.cancelRecording();

    setState(() {
      _isRecording = false;
      _isCancelling = false;
      _amplitude = 0.0;
    });
    widget.onRecordingStateChange?.call(false);

    // Haptic feedback for cancel
    HapticService.error();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_isRecording) return;

    setState(() {
      _slideOffset = details.localPosition.dx.clamp(-100.0, 0.0);
    });

    // Cancel if slid far enough
    if (_slideOffset < -80) {
      _cancelRecording();
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_isRecording) return;

    if (_slideOffset < -50) {
      _cancelRecording();
    } else {
      _stopRecording();
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    if (_isRecording) {
      return _buildRecordingUI(colors);
    }

    return GestureDetector(
      onTap: widget.enabled ? _showHoldToRecordHint : null,
      onLongPressStart: (_) => _startRecording(),
      onLongPressEnd: (_) => _stopRecording(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: widget.enabled ? colors.bgCard : colors.bgCard.withValues(alpha: 0.5),
          shape: BoxShape.circle,
          border: Border.all(color: colors.border),
        ),
        child: Icon(
          LucideIcons.mic,
          color: widget.enabled ? colors.textSecondary : colors.textPlaceholder,
          size: 20,
        ),
      ),
    );
  }

  void _showHoldToRecordHint() {
    HapticService.light();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.accentCoral,
          content: Row(
            children: [
              const Icon(LucideIcons.mic, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mantén presionado para grabar',
                  style: GoogleFonts.dmSans(color: AppColors.textWhite),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildRecordingUI(AppColorSet colors) {
    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.accentCoral.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            // Cancel hint
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.chevronLeft,
                      size: 16,
                      color: colors.textSecondary.withValues(alpha:
                        (_slideOffset.abs() / 80).clamp(0.3, 1.0),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Desliza para cancelar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Duration
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accentCoral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Recording indicator
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDuration(_duration),
                    style: GoogleFonts.dmMono(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Animated mic button
            Transform.translate(
              offset: Offset(_slideOffset, 0),
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: child,
                  );
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentCoral.withValues(alpha: 0.3 + _amplitude * 0.4),
                        blurRadius: 10 + _amplitude * 10,
                        spreadRadius: _amplitude * 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    LucideIcons.mic,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
