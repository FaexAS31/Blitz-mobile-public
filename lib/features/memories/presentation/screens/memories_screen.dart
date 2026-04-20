import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../matches/providers/match_providers.dart';
import '../../providers/memory_providers.dart';

/// Standalone memories screen with match selector.
/// Mirrors web MemoriesPage.jsx — shows active matches horizontally,
/// then memory timeline for the selected match.
class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> {
  int? _selectedMatchId;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final matchesAsync = ref.watch(enrichedMatchesProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    GestureDetector(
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
                    const SizedBox(width: 16),
                    Text(
                      'Mis Recuerdos',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Match selector
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text(
                'Selecciona un match',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              ),
            ),

            // Horizontal match chips
            SizedBox(
              height: 48,
              child: matchesAsync.when(
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: 4,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, _) => const ShimmerBox(
                    width: 100,
                    height: 40,
                    borderRadius: 24,
                  ),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Error al cargar matches',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                data: (matches) {
                  final active =
                      matches.where((m) => m.match.isActive).toList();
                  if (active.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        'No tienes matches activos aún',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: colors.textSecondary,
                        ),
                      ),
                    );
                  }

                  // Auto-select first match if none selected
                  if (_selectedMatchId == null) {
                    final firstId = active.first.match.resolvedId;
                    if (firstId != null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() => _selectedMatchId = firstId);
                        }
                      });
                    }
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: active.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final enriched = active[index];
                      final matchId = enriched.match.resolvedId;
                      final isSelected = matchId == _selectedMatchId;

                      return GestureDetector(
                        onTap: () {
                          if (matchId != null) {
                            setState(() => _selectedMatchId = matchId);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accentCoral
                                : colors.bgCard,
                            borderRadius: BorderRadius.circular(24),
                            border: isSelected
                                ? null
                                : Border.all(color: colors.border),
                          ),
                          child: Text(
                            enriched.displayName,
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Memory timeline for selected match
            Expanded(
              child: _selectedMatchId == null
                  ? _buildEmptyState(colors)
                  : _buildMemoryTimeline(colors),
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedMatchId != null
          ? FloatingActionButton(
              onPressed: () {
                final name = matchesAsync.whenOrNull(
                  data: (matches) => matches
                      .where(
                          (m) => m.match.resolvedId == _selectedMatchId)
                      .firstOrNull
                      ?.displayName,
                );
                context.push(
                  '/matches/$_selectedMatchId/add-memory${name != null ? '?name=${Uri.encodeComponent(name)}' : ''}',
                );
              },
              backgroundColor: AppColors.accentCoral,
              child: const Icon(LucideIcons.plus, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildMemoryTimeline(AppColorSet colors) {
    final memoriesAsync = ref.watch(memoriesForMatchProvider(_selectedMatchId!));

    return memoriesAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: List.generate(
            3,
            (_) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ShimmerBox(height: 100, borderRadius: 16),
            ),
          ),
        ),
      ),
      error: (_, _) => Center(
        child: Text(
          'Error al cargar recuerdos',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: colors.textSecondary,
          ),
        ),
      ),
      data: (memories) {
        if (memories.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.camera,
                      size: 40, color: colors.textPlaceholder),
                ),
                const SizedBox(height: 16),
                Text(
                  'Sin recuerdos aún',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Toca + para agregar un recuerdo',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.accentCoral,
          onRefresh: () async {
            ref.invalidate(memoriesForMatchProvider(_selectedMatchId!));
            ref.invalidate(enrichedMatchesProvider);
          },
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: memories.length,
            itemBuilder: (context, index) {
              final memory = memories[index];
              return _MemoryCard(memory: memory, colors: colors);
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(AppColorSet colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.bgCard,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.camera,
                size: 48, color: colors.textPlaceholder),
          ),
          const SizedBox(height: 16),
          Text(
            'Selecciona un match',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Elige un match para ver sus recuerdos',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({required this.memory, required this.colors});

  final MemoryModel memory;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    final date = memory.eventDate ?? memory.createdAt;
    final dateStr = date != null
        ? memory.eventDateDisplay
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _typeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _typeLabel,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _typeColor,
                  ),
                ),
              ),
              const Spacer(),
              if (dateStr.isNotEmpty)
                Text(
                  dateStr,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: colors.textPlaceholder,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            memory.title,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          if (memory.photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: _MemoryCardPhoto(
                  url: memory.photos.first.imageUrl,
                  colors: colors,
                ),
              ),
            ),
          ],
          if (memory.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              memory.notes,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: colors.textSecondary,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (memory.locationName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(LucideIcons.mapPin,
                    size: 14, color: colors.textPlaceholder),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    memory.locationName,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: colors.textPlaceholder,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String get _typeLabel {
    switch (memory.memoryType) {
      case MemoryType.photo:
        return 'Foto';
      case MemoryType.meetup:
        return 'Encuentro';
      case MemoryType.note:
        return 'Nota';
    }
  }

  Color get _typeColor {
    switch (memory.memoryType) {
      case MemoryType.photo:
        return AppColors.accentIndigo;
      case MemoryType.meetup:
        return AppColors.accentGreen;
      case MemoryType.note:
        return AppColors.accentCoral;
    }
  }
}

class _MemoryCardPhoto extends StatelessWidget {
  const _MemoryCardPhoto({required this.url, required this.colors});

  final String url;
  final AppColorSet colors;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(color: colors.borderSubtle),
      errorWidget: (_, _, _) => Container(
        color: colors.borderSubtle,
        alignment: Alignment.center,
        child: Icon(
          LucideIcons.imageOff,
          color: colors.textPlaceholder,
          size: 24,
        ),
      ),
    );
  }
}
