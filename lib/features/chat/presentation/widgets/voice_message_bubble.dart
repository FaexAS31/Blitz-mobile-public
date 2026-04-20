import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

/// A voice message playback bubble.
class VoiceMessageBubble extends StatefulWidget {
  const VoiceMessageBubble({
    super.key,
    required this.audioUrl,
    required this.durationSeconds,
    required this.isFromCurrentUser,
    required this.timeDisplay,
    this.isRead = false,
  });

  final String audioUrl;
  final int durationSeconds;
  final bool isFromCurrentUser;
  final String timeDisplay;
  final bool isRead;

  @override
  State<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends State<VoiceMessageBubble> {
  late AudioPlayer _player;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _duration = Duration(seconds: widget.durationSeconds);

    _player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
          _isLoading = state.processingState == ProcessingState.loading ||
              state.processingState == ProcessingState.buffering;
        });

        // Reset when complete
        if (state.processingState == ProcessingState.completed) {
          _player.seek(Duration.zero);
          _player.pause();
        }
      }
    });

    _player.positionStream.listen((position) {
      if (mounted) {
        setState(() => _position = position);
      }
    });

    _player.durationStream.listen((duration) {
      if (mounted && duration != null) {
        setState(() => _duration = duration);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    if (_isLoading) return;

    if (_isPlaying) {
      await _player.pause();
    } else {
      // Load if not loaded yet
      if (_player.audioSource == null) {
        setState(() => _isLoading = true);
        try {
          await _player.setUrl(widget.audioUrl);
        } catch (e) {
          debugPrint('Error loading audio: $e');
          if (mounted) {
            setState(() => _isLoading = false);
          }
          return;
        }
      }
      await _player.play();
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
    final bgColor = widget.isFromCurrentUser
        ? AppColors.accentCoral
        : colors.bgCard;
    final textColor = widget.isFromCurrentUser
        ? Colors.white
        : colors.textPrimary;
    final secondaryColor = widget.isFromCurrentUser
        ? Colors.white.withAlpha(180)
        : colors.textSecondary;

    final progress = _duration.inMilliseconds > 0
        ? _position.inMilliseconds / _duration.inMilliseconds
        : 0.0;

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.7,
        minWidth: 200,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(widget.isFromCurrentUser ? 18 : 4),
          bottomRight: Radius.circular(widget.isFromCurrentUser ? 4 : 18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Play/pause button
              GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: widget.isFromCurrentUser
                        ? Colors.white.withAlpha(50)
                        : AppColors.accentCoral.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: _isLoading
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: widget.isFromCurrentUser
                                ? Colors.white
                                : AppColors.accentCoral,
                          ),
                        )
                      : Icon(
                          _isPlaying ? LucideIcons.pause : LucideIcons.play,
                          color: widget.isFromCurrentUser
                              ? Colors.white
                              : AppColors.accentCoral,
                          size: 20,
                        ),
                ),
              ),
              const SizedBox(width: 12),

              // Waveform placeholder + progress bar
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Waveform bars (simplified visualization)
                    SizedBox(
                      height: 24,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: List.generate(20, (index) {
                          // Generate pseudo-random heights for waveform effect
                          final height = 8.0 + (index % 3) * 4.0 + (index % 5) * 2.0;
                          final isPlayed = progress > index / 20;

                          return Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              height: height,
                              decoration: BoxDecoration(
                                color: isPlayed
                                    ? textColor
                                    : secondaryColor.withAlpha(100),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Duration
                    Text(
                      _isPlaying || _position.inMilliseconds > 0
                          ? _formatDuration(_position)
                          : _formatDuration(_duration),
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Time and read receipt
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.timeDisplay,
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  color: secondaryColor,
                ),
              ),
              if (widget.isFromCurrentUser) ...[
                const SizedBox(width: 4),
                Icon(
                  widget.isRead ? LucideIcons.checkCheck : LucideIcons.check,
                  size: 14,
                  color: widget.isRead
                      ? AppColors.accentIndigo
                      : secondaryColor,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
