import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/activity_tags.dart';
import '../../providers/blitz_filter_providers.dart';
import 'blitz_filter_sheet.dart';

class BlitzFilterBar extends ConsumerWidget {
  const BlitzFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(blitzFilterProvider);
    final colors = AppColors.of(context);

    return SizedBox(
      height: 40,
      child: Row(
        children: [
          // Filter icon button
          GestureDetector(
            onTap: () => BlitzFilterSheet.show(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: filter.isActive
                    ? AppColors.accentCoral.withAlpha(25)
                    : colors.bgCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: filter.isActive
                      ? AppColors.accentCoral
                      : colors.border,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    LucideIcons.slidersHorizontal,
                    size: 18,
                    color: filter.isActive
                        ? AppColors.accentCoral
                        : colors.textSecondary,
                  ),
                  if (filter.isActive)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.accentCoral,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Active filter chips
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...filter.selectedActivities.map((activityId) {
                  final tag = ActivityTags.byId(activityId);
                  if (tag == null) return const SizedBox.shrink();

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        final updated = Set<String>.from(filter.selectedActivities)
                          ..remove(activityId);
                        ref.read(blitzFilterProvider.notifier).state =
                            filter.copyWith(selectedActivities: updated);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: tag.color.withAlpha(25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: tag.color.withAlpha(60)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(tag.emoji,
                                style: const TextStyle(fontSize: 12)),
                            const SizedBox(width: 4),
                            Text(
                              tag.label,
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tag.color,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(LucideIcons.x, size: 12, color: tag.color),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (filter.minGroupSize != null || filter.maxGroupSize != null)
                  GestureDetector(
                    onTap: () {
                      ref.read(blitzFilterProvider.notifier).state =
                          filter.copyWith(clearSizeFilter: true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.accentIndigo.withAlpha(25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.accentIndigo.withAlpha(60)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${filter.minGroupSize ?? 2}-${filter.maxGroupSize ?? 10} members',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentIndigo,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(LucideIcons.x,
                              size: 12, color: AppColors.accentIndigo),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
