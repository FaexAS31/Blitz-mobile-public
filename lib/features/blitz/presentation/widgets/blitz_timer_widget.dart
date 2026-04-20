import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';

/// Displays a countdown timer for an active Blitz session.
class BlitzTimerWidget extends StatefulWidget {
  const BlitzTimerWidget({
    super.key,
    required this.blitz,
    this.onExpired,
  });

  final BlitzModel blitz;
  final VoidCallback? onExpired;

  @override
  State<BlitzTimerWidget> createState() => _BlitzTimerWidgetState();
}

class _BlitzTimerWidgetState extends State<BlitzTimerWidget> {
  Timer? _timer;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(BlitzTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.blitz.expiresAt != widget.blitz.expiresAt) {
      _calculateRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _calculateRemaining() {
    if (widget.blitz.expiresAt == null) {
      _remainingSeconds = 0;
      return;
    }
    final diff = widget.blitz.expiresAt!.difference(DateTime.now());
    _remainingSeconds = diff.inSeconds > 0 ? diff.inSeconds : 0;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        widget.onExpired?.call();
      }
    });
  }

  String get _formattedTime {
    final s = _remainingSeconds;
    if (s >= 86400) {
      final d = s ~/ 86400;
      final h = (s % 86400) ~/ 3600;
      return '${d}d ${h}h';
    }
    if (s >= 3600) {
      final h = s ~/ 3600;
      final m = (s % 3600) ~/ 60;
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
    final minutes = s ~/ 60;
    final seconds = s % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // LIVE dot
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.textWhite,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'LIVE',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textWhite,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _formattedTime,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textWhite,
            ),
          ),
        ],
      ),
    );
  }
}
