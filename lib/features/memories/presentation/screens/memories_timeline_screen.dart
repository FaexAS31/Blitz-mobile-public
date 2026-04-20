import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../providers/memory_providers.dart';

class MemoriesTimelineScreen extends ConsumerWidget {
  const MemoriesTimelineScreen({
    super.key,
    required this.matchId,
    this.matchName,
  });

  final int matchId;
  final String? matchName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final memoriesAsync = ref.watch(memoriesForMatchProvider(matchId));

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, colors),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.accentCoral,
                onRefresh: () async {
                  ref.invalidate(memoriesForMatchProvider(matchId));
                  await ref.read(memoriesForMatchProvider(matchId).future);
                },
                child: memoriesAsync.when(
                  data: (memories) => memories.isEmpty
                      ? _buildEmptyState(context, colors)
                      : _buildTimeline(context, colors, memories),
                  loading: () => _buildLoading(colors),
                  error: (e, _) => _buildError(context, ref, colors),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await context.push<bool>(
            '/matches/$matchId/add-memory?name=${Uri.encodeComponent(matchName ?? '')}',
          );
          if (result == true) {
            ref.invalidate(memoriesForMatchProvider(matchId));
          }
        },
        backgroundColor: AppColors.accentCoral,
        icon: const Icon(LucideIcons.plus, color: Colors.white, size: 20),
        label: Text(
          'Agregar recuerdo',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppColorSet colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recuerdos',
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                if (matchName != null && matchName!.isNotEmpty)
                  Text(
                    matchName!,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppColorSet colors) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.accentCoral.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.bookOpen, size: 36, color: AppColors.accentCoral),
              ),
              const SizedBox(height: 20),
              Text(
                'Sin recuerdos aún',
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Empieza a capturar momentos con tu match.',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimeline(BuildContext context, AppColorSet colors, List<MemoryModel> memories) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
      itemCount: memories.length,
      itemBuilder: (context, index) {
        final memory = memories[index];
        final isFirst = index == 0;
        final isLast = index == memories.length - 1;
        return _MemoryTimelineEntry(
          memory: memory,
          isFirst: isFirst,
          isLast: isLast,
          colors: colors,
        );
      },
    );
  }

  Widget _buildLoading(AppColorSet colors) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      itemCount: 3,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    shape: BoxShape.circle,
                  ),
                ),
                if (index < 2)
                  Container(
                    width: 2,
                    height: 80,
                    color: colors.borderSubtle,
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: 120,
                    decoration: BoxDecoration(
                      color: colors.borderSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 12,
                    width: 80,
                    decoration: BoxDecoration(
                      color: colors.borderSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 60,
                    decoration: BoxDecoration(
                      color: colors.borderSubtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, AppColorSet colors) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.alertCircle, size: 48, color: colors.textSecondary),
              const SizedBox(height: 16),
              Text(
                'No se pudieron cargar los recuerdos',
                style: GoogleFonts.dmSans(fontSize: 16, color: colors.textPrimary),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.invalidate(memoriesForMatchProvider(matchId)),
                child: Text(
                  'Reintentar',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentCoral,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MemoryTimelineEntry extends StatelessWidget {
  const _MemoryTimelineEntry({
    required this.memory,
    required this.isFirst,
    required this.isLast,
    required this.colors,
  });

  final MemoryModel memory;
  final bool isFirst;
  final bool isLast;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    final (icon, iconColor) = _memoryIcon(memory.memoryType);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline rail
          SizedBox(
            width: 40,
            child: Column(
              children: [
                // Top line
                Container(
                  width: 2,
                  height: 8,
                  color: isFirst ? Colors.transparent : colors.border,
                ),
                // Dot
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconColor.withAlpha(25),
                    shape: BoxShape.circle,
                    border: Border.all(color: iconColor.withAlpha(80), width: 2),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                // Bottom line
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : colors.border,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // Content card
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + type badge
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          memory.title,
                          style: GoogleFonts.bricolageGrotesque(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: iconColor.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _memoryTypeLabel(memory.memoryType),
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Date
                  Row(
                    children: [
                      Icon(LucideIcons.calendar, size: 13, color: colors.textPlaceholder),
                      const SizedBox(width: 4),
                      Text(
                        memory.eventDateDisplay,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: colors.textPlaceholder,
                        ),
                      ),
                      if (memory.locationName.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        Icon(LucideIcons.mapPin, size: 13, color: colors.textPlaceholder),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            memory.locationName,
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: colors.textPlaceholder,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  // Photos
                  if (memory.photos.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _MemoryPhotos(photos: memory.photos, colors: colors),
                  ],
                  // Notes
                  if (memory.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      memory.notes,
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: colors.textSecondary,
                        height: 1.5,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color) _memoryIcon(MemoryType type) {
    switch (type) {
      case MemoryType.photo:
        return (LucideIcons.camera, AppColors.accentIndigo);
      case MemoryType.meetup:
        return (LucideIcons.mapPin, AppColors.accentGreen);
      case MemoryType.note:
        return (LucideIcons.fileText, AppColors.accentCoral);
    }
  }

  String _memoryTypeLabel(MemoryType type) {
    switch (type) {
      case MemoryType.photo:
        return 'Foto';
      case MemoryType.meetup:
        return 'Encuentro';
      case MemoryType.note:
        return 'Nota';
    }
  }
}

class _MemoryPhotos extends StatelessWidget {
  const _MemoryPhotos({required this.photos, required this.colors});

  final List<MemoryPhotoModel> photos;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    if (photos.length == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: _Photo(url: photos.first.imageUrl, colors: colors),
        ),
      );
    }

    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 96,
            height: 96,
            child: _Photo(url: photos[i].imageUrl, colors: colors),
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url, required this.colors});

  final String url;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _fallback();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(color: colors.borderSubtle),
      errorWidget: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() => Container(
        color: colors.borderSubtle,
        child: Icon(LucideIcons.imageOff, size: 24, color: colors.textPlaceholder),
      );
}
