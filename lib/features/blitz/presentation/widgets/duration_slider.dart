import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';

/// Custom slider for selecting Blitz duration (30 minutes to 3 hours).
class DurationSlider extends StatelessWidget {
  const DurationSlider({
    super.key,
    required this.value,
    required this.onChanged,
  });

  /// Current duration in minutes (30-180).
  final int value;

  /// Callback when duration changes.
  final ValueChanged<int> onChanged;

  /// Available duration options in minutes.
  static const List<int> durations = [30, 60, 90, 120, 150, 180];

  /// Labels for the tick marks.
  static const List<String> labels = ['30m', '1h', '1.5h', '2h', '2.5h', '3h'];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Find the closest index for the current value
    int currentIndex = durations.indexOf(value);
    if (currentIndex == -1) {
      // Find closest duration
      currentIndex = 0;
      int minDiff = (durations[0] - value).abs();
      for (int i = 1; i < durations.length; i++) {
        final diff = (durations[i] - value).abs();
        if (diff < minDiff) {
          minDiff = diff;
          currentIndex = i;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Duration',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        // Current duration display
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: colors.badgeCoral,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.timer_outlined,
                size: 18,
                color: AppColors.accentCoral,
              ),
              const SizedBox(width: 8),
              Text(
                _formatDuration(value),
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentCoral,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Slider
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 8,
            activeTrackColor: AppColors.accentCoral,
            inactiveTrackColor: colors.bgCard,
            thumbColor: AppColors.accentCoral,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
            overlayColor: AppColors.accentCoral.withValues(alpha: 0.2),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 4),
            activeTickMarkColor: Colors.white,
            inactiveTickMarkColor: colors.border,
          ),
          child: Slider(
            value: currentIndex.toDouble(),
            min: 0,
            max: (durations.length - 1).toDouble(),
            divisions: durations.length - 1,
            onChanged: (val) {
              final index = val.round();
              onChanged(durations[index]);
            },
          ),
        ),
        // Tick labels
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: labels
                .asMap()
                .entries
                .map((entry) => Text(
                      entry.value,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: entry.key == currentIndex
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: entry.key == currentIndex
                            ? AppColors.accentCoral
                            : colors.textSecondary,
                      ),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return '$minutes minutes';
    } else if (minutes == 60) {
      return '1 hour';
    } else if (minutes % 60 == 0) {
      return '${minutes ~/ 60} hours';
    } else {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return '$hours hour${hours > 1 ? 's' : ''} $mins min';
    }
  }
}
