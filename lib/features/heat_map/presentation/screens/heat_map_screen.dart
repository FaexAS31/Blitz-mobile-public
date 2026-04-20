import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/activity_tags.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import '../../providers/heat_map_providers.dart';

/// Heat map screen showing real Blitz activity hotspots on an OpenStreetMap.
class HeatMapScreen extends ConsumerStatefulWidget {
  const HeatMapScreen({super.key});

  @override
  ConsumerState<HeatMapScreen> createState() => _HeatMapScreenState();
}

class _HeatMapScreenState extends ConsumerState<HeatMapScreen> {
  final MapController _mapController = MapController();

  // Default center (Tijuana) — overridden by user location when available.
  static const _defaultCenter = LatLng(32.5149, -117.0382);
  static const _defaultZoom = 13.0;

  // Track the resolved center so re-center button can use it.
  LatLng _resolvedCenter = _defaultCenter;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final heatMapAsync = ref.watch(heatMapDataProvider);
    final userLocationAsync = ref.watch(userLocationProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, ref, heatMapAsync),
            Expanded(
              child: heatMapAsync.when(
                data: (data) => _buildContent(context, data, userLocationAsync),
                loading: () => _buildMapLoading(),
                error: (e, _) => _buildMapError(ref, e),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
      BuildContext context, WidgetRef ref, AsyncValue<HeatMapData> heatMapAsync) {
    final colors = AppColors.of(context);
    final selectedRange = ref.watch(heatMapTimeRangeProvider);
    final hasFullHeatMap = ref.watch(planFeaturesProvider).hasFeature('full_heat_map');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => context.pop(),
                child: Icon(
                  LucideIcons.chevronLeft,
                  size: 24,
                  color: colors.textPrimary,
                ),
              ),
              Text(
                'Heat Map',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(width: 24),
            ],
          ),
          const SizedBox(height: 8),
          // Time range selector
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: HeatMapTimeRange.values.map((range) {
              final isSelected = range == selectedRange;
              final isLocked = !hasFullHeatMap && range != HeatMapTimeRange.day24h;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () {
                    if (isLocked) {
                      UpgradePromptSheet.show(context, 'full_heat_map');
                      return;
                    }
                    ref.read(heatMapTimeRangeProvider.notifier).state = range;
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.accentCoral : colors.bgCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.accentCoral
                            : colors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          range.label,
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : isLocked
                                    ? colors.textPlaceholder
                                    : colors.textSecondary,
                          ),
                        ),
                        if (isLocked) ...[
                          const SizedBox(width: 4),
                          Icon(
                            LucideIcons.lock,
                            size: 12,
                            color: isSelected ? Colors.white : colors.textPlaceholder,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMapLoading() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.accentCoral),
    );
  }

  Widget _buildMapError(WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: ErrorState(
          message: 'No se pudo cargar el mapa',
          details: error.toString(),
          onRetry: () {
            ref.invalidate(heatMapDataProvider);
            ref.invalidate(userLocationProvider);
          },
          compact: true,
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, HeatMapData data, AsyncValue userLocationAsync) {
    // Determine map center: user location > default (Tijuana).
    // Map is freely movable — no auto-centering on heat data.
    LatLng center = _defaultCenter;
    double zoom = _defaultZoom;

    final userPos = userLocationAsync.valueOrNull;
    if (userPos != null) {
      center = LatLng(userPos.latitude, userPos.longitude);
    }
    _resolvedCenter = center;

    return Column(
      children: [
        // Map
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: zoom,
                  minZoom: 5,
                  maxZoom: 18,
                ),
                children: [
                  // OpenStreetMap tiles
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.blitz.app',
                  ),

                  // Heat zone circles
                  if (data.isNotEmpty)
                    CircleLayer(
                      circles: data.cells.map((cell) {
                        final activityTag = ActivityTags.byId(cell.trendingActivity);
                        final color = activityTag?.color ?? AppColors.accentCoral;
                        return CircleMarker(
                          point: LatLng(cell.lat, cell.lng),
                          radius: cell.radiusM.toDouble().clamp(200, 800),
                          useRadiusInMeter: true,
                          color: color.withValues(alpha: cell.intensity * 0.35),
                          borderColor: color.withValues(alpha: cell.intensity * 0.6),
                          borderStrokeWidth: 2,
                        );
                      }).toList(),
                    ),

                  // Activity markers
                  if (data.isNotEmpty)
                    MarkerLayer(
                      markers: data.cells.map((cell) {
                        final activityTag = ActivityTags.byId(cell.trendingActivity);
                        final color = activityTag?.color ?? AppColors.accentCoral;
                        final markerSize = 48 + (cell.intensity * 12);
                        return Marker(
                          point: LatLng(cell.lat, cell.lng),
                          width: markerSize,
                          height: markerSize + 20,
                          child: GestureDetector(
                            onTap: () => _showZoneDetail(context, cell),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: markerSize,
                                  height: markerSize,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.4),
                                        blurRadius: 10,
                                        spreadRadius: 3,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      activityTag?.emoji ?? '\u{1F525}',
                                      style: TextStyle(fontSize: markerSize * 0.45),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.15),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    '${cell.count}',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                  // User location marker
                  if (userPos != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(userPos.latitude, userPos.longitude),
                          width: 24,
                          height: 24,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.accentIndigo,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.accentIndigo.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),

              // Empty state overlay
              if (data.isEmpty)
                Center(child: _buildEmptyOverlay(context, ref)),

              // Re-center button
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton.small(
                  heroTag: 'heatmap_recenter',
                  backgroundColor: Colors.white,
                  onPressed: () {
                    _mapController.move(_resolvedCenter, _defaultZoom);
                  },
                  child: const Icon(
                    LucideIcons.locate,
                    color: AppColors.accentIndigo,
                    size: 20,
                  ),
                ),
              ),

              // Refresh button
              Positioned(
                bottom: 16,
                left: 16,
                child: FloatingActionButton.small(
                  heroTag: 'heatmap_refresh',
                  backgroundColor: Colors.white,
                  onPressed: () {
                    ref.invalidate(heatMapDataProvider);
                    ref.invalidate(userLocationProvider);
                  },
                  child: const Icon(
                    LucideIcons.refreshCw,
                    color: AppColors.accentCoral,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Bottom stats panel
        _buildStatsPanel(context, data),
      ],
    );
  }

  Widget _buildEmptyOverlay(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final selectedRange = ref.watch(heatMapTimeRangeProvider);
    final hasFullHeatMap =
        ref.watch(planFeaturesProvider).hasFeature('full_heat_map');
    final isFreemiumOn24h =
        !hasFullHeatMap && selectedRange == HeatMapTimeRange.day24h;

    final title = isFreemiumOn24h
        ? 'Sin actividad en 24h'
        : 'Aún no hay zonas activas';
    final subtitle = isFreemiumOn24h
        ? 'No se han iniciado Blitzes cerca\nen las últimas 24 horas'
        : 'Las zonas calientes aparecen cuando\nlos grupos inician Blitzes en la zona';

    return Container(
      margin: const EdgeInsets.all(40),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bgPage.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              LucideIcons.mapPin,
              size: 32,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          if (isFreemiumOn24h) ...[
            GestureDetector(
              onTap: () => UpgradePromptSheet.show(context, 'full_heat_map'),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.accentCoral, AppColors.accentIndigo],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.lock, size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Desbloquea 7d y 30d',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '¡Inicia un Blitz para encender el mapa!',
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: colors.textSecondary,
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.accentCoral.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '¡Inicia un Blitz para encender el mapa!',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentCoral,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _timeRangeDisplayLabel(int hoursBack) {
    if (hoursBack <= 24) return 'Últimas 24h';
    if (hoursBack <= 168) return 'Últimos 7 días';
    return 'Últimos 30 días';
  }

  Widget _buildStatsPanel(BuildContext context, HeatMapData data) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        color: colors.bgPage,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Trending activities
          if (data.trendingActivities.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Actividades populares',
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  _timeRangeDisplayLabel(data.hoursBack),
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: data.trendingActivities.length.clamp(0, 5),
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final trending = data.trendingActivities[i];
                  final tag = ActivityTags.byId(trending.activity);
                  if (tag == null) return const SizedBox.shrink();
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: tag.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                      border:
                          Border.all(color: tag.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(tag.emoji, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Text(
                          tag.label,
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tag.color,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: tag.color,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${trending.count}',
                            style: GoogleFonts.dmSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Stats row
          Row(
            children: [
              Expanded(
                child: _buildStatChip(
                  LucideIcons.zap,
                  '${data.totalBlitzes}',
                  'Blitzes',
                  AppColors.accentCoral,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatChip(
                  LucideIcons.flame,
                  '${data.hotZones}',
                  'Zonas',
                  AppColors.accentIndigo,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatChip(
                  LucideIcons.mapPin,
                  '~500m',
                  'Radio',
                  AppColors.accentGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(
      IconData icon, String value, String label, Color color) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showZoneDetail(BuildContext context, HeatMapCell cell) {
    final colors = AppColors.of(context);
    final activityTag = ActivityTags.byId(cell.trendingActivity);
    final markerColor = activityTag?.color ?? AppColors.accentCoral;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: markerColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      activityTag?.emoji ?? '\u{1F525}',
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activityTag?.label ?? 'Hot Zone',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${cell.count} blitzes en esta zona',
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
            const SizedBox(height: 20),

            // All activities in zone
            if (cell.activities.isNotEmpty) ...[
              Text(
                'Actividades aquí',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cell.activities.entries.map((entry) {
                  final tag = ActivityTags.byId(entry.key);
                  if (tag == null) return const SizedBox.shrink();
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: tag.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: tag.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(tag.emoji, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 6),
                        Text(
                          '${tag.label} (${entry.value})',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tag.color,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            // Stats row
            Row(
              children: [
                Expanded(
                  child: _buildDetailStat(
                    LucideIcons.zap,
                    '${cell.count}',
                    'Blitzes en zona',
                    AppColors.accentCoral,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDetailStat(
                    LucideIcons.mapPin,
                    '~${cell.radiusM}m',
                    'Radio',
                    AppColors.accentIndigo,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailStat(
      IconData icon, String value, String label, Color color) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
