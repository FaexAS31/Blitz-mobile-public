import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/zone_stats_model.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../providers/heat_map_providers.dart';

/// Premium heat map screen with zone details panel.
class HeatMapPremiumScreen extends ConsumerWidget {
  const HeatMapPremiumScreen({
    super.key,
    required this.zoneName,
  });

  final String zoneName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final zoneAsync = ref.watch(zoneStatsByNameProvider(zoneName));

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: zoneAsync.when(
          data: (zone) => _buildContent(context, ref, zone),
          loading: () => _buildLoading(context),
          error: (e, _) => _buildError(context, ref, e),
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Column(
      children: [
        _buildHeader(context),
        const Expanded(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accentCoral),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return Column(
      children: [
        _buildHeader(context),
        Expanded(
          child: ErrorState(
            message: 'No se pudieron cargar detalles de zona',
            details: error.toString(),
            onRetry: () => ref.invalidate(zoneStatsByNameProvider(zoneName)),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, ZoneStatsModel? zone) {
    // Use default values if zone not found
    final stats = zone ?? ZoneStatsModel(
      zoneId: 'unknown',
      zoneName: zoneName,
      centerLat: 0,
      centerLng: 0,
      groupsLive: 0,
      activityLevel: 'low',
    );

    return Column(
      children: [
        // Header
        _buildHeader(context),

        // Map container (smaller)
        _buildMapContainer(context, stats),

        // Zone detail panel (expandable)
        Expanded(
          child: _buildZoneDetailPanel(context, stats),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button
          GestureDetector(
            onTap: () => context.pop(),
            child: Icon(
              LucideIcons.chevronLeft,
              size: 24,
              color: colors.textPrimary,
            ),
          ),

          // Title
          Text(
            'Heat Map',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),

          // Premium badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.accentIndigo,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  LucideIcons.crown,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  'Premium',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapContainer(BuildContext context, ZoneStatsModel zone) {
    final zoneSize = _getZoneSizeByActivity(zone.activityLevel);
    final opacity = _getOpacityByActivity(zone.activityLevel);

    return Container(
      height: 320,
      width: double.infinity,
      color: const Color(0xFFE8EEF4),
      child: Stack(
        children: [
          // Grid lines
          CustomPaint(
            size: const Size(double.infinity, 320),
            painter: _PremiumGridPainter(),
          ),

          // Main heat zone (centered)
          Positioned(
            left: (MediaQueryData.fromView(WidgetsBinding.instance.platformDispatcher.views.first).size.width - zoneSize) / 2 - 20,
            top: (320 - zoneSize) / 2 - 20,
            child: _buildHeatZone(zoneSize, opacity),
          ),

          // Secondary zone (smaller, offset)
          Positioned(
            left: 50,
            top: 40,
            child: _buildHeatZone(80, 0.3),
          ),

          // Selected marker (main zone)
          Positioned(
            left: (MediaQueryData.fromView(WidgetsBinding.instance.platformDispatcher.views.first).size.width - 36) / 2 - 20,
            top: 140,
            child: _buildSelectedMarker(context, 36, '${zone.groupsLive} groups'),
          ),

          // Secondary marker
          Positioned(
            left: 75,
            top: 60,
            child: _buildSecondaryMarker(28),
          ),
        ],
      ),
    );
  }

  double _getZoneSizeByActivity(String level) {
    switch (level) {
      case 'high':
        return 160;
      case 'medium':
        return 130;
      default:
        return 100;
    }
  }

  double _getOpacityByActivity(String level) {
    switch (level) {
      case 'high':
        return 0.7;
      case 'medium':
        return 0.5;
      default:
        return 0.3;
    }
  }

  Widget _buildHeatZone(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.accentCoral.withValues(alpha: opacity),
            AppColors.accentCoral.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedMarker(BuildContext context, double size, String label) {
    final colors = AppColors.of(context);

    return Column(
      children: [
        Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: AppColors.accentCoral,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              LucideIcons.users,
              size: size * 0.5,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: colors.textPrimary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecondaryMarker(double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.accentCoral,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          LucideIcons.users,
          size: size * 0.5,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildZoneDetailPanel(BuildContext context, ZoneStatsModel zone) {
    final colors = AppColors.of(context);

    // Parse hourly trend data - convert Map<String, int> to List<double>
    final List<double> hourlyData;
    final List<String> hours;
    if (zone.hourlyTrend.isNotEmpty) {
      // Sort by hour key and extract values
      final sortedEntries = zone.hourlyTrend.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      hourlyData = sortedEntries.map((e) => e.value.toDouble()).toList();
      hours = sortedEntries.map((e) => e.key).toList();
    } else {
      hourlyData = [0.3, 0.5, 0.7, 1.0, 0.8, 0.4];
      hours = ['5pm', '6pm', '7pm', '8pm', '9pm', '10pm'];
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Zone header
            _buildZoneHeader(context, zone),

            const SizedBox(height: 16),

            // Stats row
            _buildStatsRow(context, zone),

            const SizedBox(height: 16),

            // Trend section
            _buildTrendSection(context, hourlyData, hours, zone.peakHourDisplay),

            const SizedBox(height: 16),

            // Insight card
            _buildInsightCard(context, zone),
          ],
        ),
      ),
    );
  }

  Widget _buildZoneHeader(BuildContext context, ZoneStatsModel zone) {
    final colors = AppColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            zone.zoneName,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: zone.isActive ? colors.badgeCoral : colors.bgCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: zone.isActive ? AppColors.accentCoral : colors.textSecondary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                zone.isActive ? '${zone.groupsLive} LIVE' : 'QUIET',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: zone.isActive ? AppColors.accentCoral : colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(BuildContext context, ZoneStatsModel zone) {
    final colors = AppColors.of(context);

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            '${zone.groupsLive}',
            'Groups LIVE',
            AppColors.accentCoral,
            colors.badgeCoral,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            '${zone.peopleCount}',
            'People',
            AppColors.accentGreen,
            colors.badgeGreen,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            zone.peakHourDisplay,
            'Peak Hour',
            AppColors.accentIndigo,
            colors.badgeIndigo,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String value,
    String label,
    Color accentColor,
    Color bgColor,
  ) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTrendSection(BuildContext context, List<double> hourlyData, List<String> hours, String peakHour) {
    final colors = AppColors.of(context);

    // Normalize data
    final maxVal = hourlyData.isEmpty ? 1.0 : hourlyData.reduce((a, b) => a > b ? a : b);
    final normalizedData = hourlyData.map((v) => maxVal > 0 ? v / maxVal : 0.0).toList();

    return Column(
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hourly Trend',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            Text(
              'Today',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Bar chart
        SizedBox(
          height: 80,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(normalizedData.length, (index) {
              final value = normalizedData[index];
              final isMax = value == 1.0;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Container(
                    height: 80 * (value > 0 ? value : 0.1),
                    decoration: BoxDecoration(
                      color: isMax
                          ? AppColors.accentCoral
                          : AppColors.accentCoral.withValues(alpha: 0.3 + (value * 0.4)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        const SizedBox(height: 8),

        // Time labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: hours.map((hour) {
            final isPeak = peakHour.isNotEmpty && hour.toLowerCase().contains(peakHour.toLowerCase());
            return Text(
              hour,
              style: GoogleFonts.dmSans(
                fontSize: 10,
                fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                color: isPeak ? AppColors.accentCoral : colors.textPlaceholder,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildInsightCard(BuildContext context, ZoneStatsModel zone) {
    final colors = AppColors.of(context);

    // Dynamic insight based on zone activity
    final String insight;
    if (zone.activityLevel == 'high') {
      insight = 'This zone is currently very active. Great time to start a Blitz!';
    } else if (zone.activityLevel == 'medium') {
      insight = 'Moderate activity in this area. ${zone.peakHour != null ? "Peak time is around ${zone.peakHourDisplay}." : "Activity may increase later."}';
    } else {
      insight = 'This zone is quiet now. ${zone.peakHour != null ? "Try again around ${zone.peakHourDisplay} for more activity." : "Check back later for more groups."}';
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accentIndigo.withValues(alpha: 0.1),
            AppColors.accentIndigo.withValues(alpha: 0.03),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accentIndigo),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              LucideIcons.lightbulb,
              size: 20,
              color: Colors.white,
            ),
          ),

          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Zone Insight',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentIndigo,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  insight,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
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

/// Custom painter for premium grid lines
class _PremiumGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD0D8E0)
      ..strokeWidth = 3;

    // Horizontal lines
    canvas.drawLine(
      const Offset(0, 80),
      Offset(size.width, 80),
      paint,
    );
    canvas.drawLine(
      const Offset(0, 160),
      Offset(size.width, 160),
      paint,
    );
    canvas.drawLine(
      const Offset(0, 240),
      Offset(size.width, 240),
      paint,
    );

    // Vertical lines
    canvas.drawLine(
      const Offset(130, 0),
      Offset(130, size.height),
      paint,
    );
    canvas.drawLine(
      const Offset(260, 0),
      Offset(260, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
