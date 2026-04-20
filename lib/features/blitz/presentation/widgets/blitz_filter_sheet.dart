import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/activity_tags.dart';
import '../../providers/blitz_filter_providers.dart';

class BlitzFilterSheet extends ConsumerStatefulWidget {
  const BlitzFilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const BlitzFilterSheet(),
    );
  }

  @override
  ConsumerState<BlitzFilterSheet> createState() => _BlitzFilterSheetState();
}

class _BlitzFilterSheetState extends ConsumerState<BlitzFilterSheet> {
  late Set<String> _selectedActivities;
  double _minSize = 2;
  double _maxSize = 10;
  bool _sizeFilterActive = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(blitzFilterProvider);
    _selectedActivities = Set<String>.from(current.selectedActivities);
    if (current.minGroupSize != null || current.maxGroupSize != null) {
      _sizeFilterActive = true;
      _minSize = (current.minGroupSize ?? 2).toDouble();
      _maxSize = (current.maxGroupSize ?? 10).toDouble();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Title + Clear
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter Groups',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              GestureDetector(
                onTap: _clearAll,
                child: Text(
                  'Clear All',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentCoral,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Activity filter
          Text(
            'Activity',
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
            children: ActivityTags.all.map((tag) {
              final isSelected = _selectedActivities.contains(tag.id);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedActivities.remove(tag.id);
                    } else {
                      _selectedActivities.add(tag.id);
                    }
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? tag.color.withAlpha(30)
                        : colors.bgCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? tag.color : colors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tag.emoji, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(
                        tag.label,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? tag.color : colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          // Group size filter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Group Size',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
              Switch.adaptive(
                value: _sizeFilterActive,
                activeTrackColor: AppColors.accentCoral,
                onChanged: (v) => setState(() => _sizeFilterActive = v),
              ),
            ],
          ),
          if (_sizeFilterActive) ...[
            RangeSlider(
              values: RangeValues(_minSize, _maxSize),
              min: 2,
              max: 10,
              divisions: 8,
              activeColor: AppColors.accentCoral,
              labels: RangeLabels(
                _minSize.round().toString(),
                _maxSize.round().toString(),
              ),
              onChanged: (values) {
                setState(() {
                  _minSize = values.start;
                  _maxSize = values.end;
                });
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Min: ${_minSize.round()}',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  'Max: ${_maxSize.round()}',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Apply button
          GestureDetector(
            onTap: _apply,
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  'Apply Filters',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textWhite,
                  ),
                ),
              ),
            ),
          ),

          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }

  void _clearAll() {
    setState(() {
      _selectedActivities.clear();
      _sizeFilterActive = false;
      _minSize = 2;
      _maxSize = 10;
    });
  }

  void _apply() {
    ref.read(blitzFilterProvider.notifier).state = BlitzFilter(
      selectedActivities: Set<String>.from(_selectedActivities),
      minGroupSize: _sizeFilterActive ? _minSize.round() : null,
      maxGroupSize: _sizeFilterActive ? _maxSize.round() : null,
    );
    Navigator.pop(context);
  }
}
