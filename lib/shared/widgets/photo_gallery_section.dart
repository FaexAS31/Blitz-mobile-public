import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/services/haptic_service.dart';
import '../../core/theme/app_colors.dart';
import '../models/profile_photo_model.dart';

/// Gallery section for displaying and managing profile photos.
///
/// Shows a horizontal row of photo thumbnails (80x80px) with:
/// - Add button (dashed border with plus icon)
/// - Photo thumbnails with delete option
/// - Support for up to 6 photos
class PhotoGallerySection extends StatelessWidget {
  const PhotoGallerySection({
    super.key,
    required this.photos,
    required this.onAddPhoto,
    required this.onDeletePhoto,
    this.onPhotoTap,
    this.maxPhotos = 6,
    this.isLoading = false,
    this.title = 'Agregar fotos',
    this.subtitle,
    this.reorderable = false,
    this.onReorder,
  });

  /// List of gallery photos.
  final List<ProfilePhotoModel> photos;

  /// Callback when add button is tapped.
  final VoidCallback onAddPhoto;

  /// Callback when delete is triggered for a photo.
  final void Function(ProfilePhotoModel photo) onDeletePhoto;

  /// Optional callback when a photo is tapped.
  final void Function(ProfilePhotoModel photo)? onPhotoTap;

  /// Maximum number of photos allowed.
  final int maxPhotos;

  /// Whether the section is in a loading state.
  final bool isLoading;

  /// Section title.
  final String title;

  /// Optional subtitle (e.g., "Optional • Up to 6 photos").
  final String? subtitle;

  /// Whether the gallery supports drag-and-drop reordering.
  final bool reorderable;

  /// Callback when photos are reordered.
  final void Function(int oldIndex, int newIndex)? onReorder;

  bool get _canAddMore => photos.length < maxPhotos;

  Widget _buildStaticRow() {
    return ListView(
      scrollDirection: Axis.horizontal,
      children: [
        if (_canAddMore) ...[
          _AddPhotoButton(onTap: onAddPhoto, isLoading: isLoading),
          const SizedBox(width: 12),
        ],
        ...photos.map((photo) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _PhotoThumbnail(
                photo: photo,
                onTap: onPhotoTap != null ? () => onPhotoTap!(photo) : null,
                onDelete: () => onDeletePhoto(photo),
              ),
            )),
      ],
    );
  }

  Widget _buildReorderableRow() {
    // Build children: add-button first (non-reorderable), then photos
    final items = <Widget>[];
    if (_canAddMore) {
      items.add(Padding(
        key: const ValueKey('__add_button__'),
        padding: const EdgeInsets.only(right: 12),
        child: _AddPhotoButton(onTap: onAddPhoto, isLoading: isLoading),
      ));
    }
    for (var i = 0; i < photos.length; i++) {
      final photo = photos[i];
      items.add(Padding(
        key: ValueKey(photo.id ?? photo.imageUrl),
        padding: const EdgeInsets.only(right: 12),
        child: _PhotoThumbnail(
          photo: photo,
          onTap: onPhotoTap != null ? () => onPhotoTap!(photo) : null,
          onDelete: () => onDeletePhoto(photo),
        ),
      ));
    }

    final addOffset = _canAddMore ? 1 : 0;

    return ReorderableListView(
      scrollDirection: Axis.horizontal,
      buildDefaultDragHandles: false,
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final scale = 1.0 + (animation.value * 0.05);
            return Transform.scale(scale: scale, child: child);
          },
          child: child,
        );
      },
      onReorderStart: (_) => HapticService.medium(),
      onReorder: (oldIndex, newIndex) {
        // Adjust for add-button offset
        final adjustedOld = oldIndex - addOffset;
        var adjustedNew = newIndex - addOffset;
        // Don't allow reordering the add-button
        if (adjustedOld < 0 || adjustedNew < 0) return;
        if (adjustedNew > adjustedOld) adjustedNew--;
        if (adjustedOld == adjustedNew) return;
        onReorder?.call(adjustedOld, adjustedNew);
      },
      children: [
        for (var i = 0; i < items.length; i++)
          i < addOffset
              ? items[i]
              : ReorderableDragStartListener(
                  key: items[i].key!,
                  index: i,
                  child: items[i],
                ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Text(
              title,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(width: 8),
              Text(
                subtitle!,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        // Photo row
        SizedBox(
          height: 80,
          child: reorderable && onReorder != null && photos.length > 1
              ? _buildReorderableRow()
              : _buildStaticRow(),
        ),
      ],
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({
    required this.onTap,
    required this.isLoading,
  });

  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colors.border,
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: CustomPaint(
          painter: _DashedBorderPainter(borderColor: colors.border),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: AppColors.accentCoral,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(
                    LucideIcons.plus,
                    color: AppColors.accentCoral,
                    size: 28,
                  ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color borderColor;

  _DashedBorderPainter({required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = borderColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(12),
      ));

    final pathMetrics = path.computeMetrics();
    for (final metric in pathMetrics) {
      double distance = 0;
      while (distance < metric.length) {
        final extractPath = metric.extractPath(
          distance,
          distance + dashWidth,
        );
        canvas.drawPath(extractPath, paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}

class _PhotoThumbnail extends StatelessWidget {
  const _PhotoThumbnail({
    required this.photo,
    this.onTap,
    required this.onDelete,
  });

  final ProfilePhotoModel photo;
  final VoidCallback? onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final displayUrl = photo.thumbnailUrl?.isNotEmpty == true
        ? photo.thumbnailUrl!
        : photo.imageUrl;

    return GestureDetector(
      onTap: onTap,
      onLongPress: () => _showDeleteDialog(context),
      child: Stack(
        children: [
          // Photo
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: colors.bgCard,
            ),
            clipBehavior: Clip.antiAlias,
            child: CachedNetworkImage(
              imageUrl: displayUrl,
              fit: BoxFit.cover,
              width: 80,
              height: 80,
              placeholder: (_, _) => Container(
                color: colors.bgCard,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: AppColors.accentCoral,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),
              errorWidget: (_, _, _) => Container(
                color: colors.bgCard,
                child: Icon(
                  LucideIcons.imageOff,
                  color: colors.textSecondary,
                  size: 24,
                ),
              ),
            ),
          ),
          // Delete button (small X in corner)
          Positioned(
            right: 4,
            top: 4,
            child: GestureDetector(
              onTap: () => _showDeleteDialog(context),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.x,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    final colors = AppColors.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar foto'),
        content: const Text('¿Seguro que quieres eliminar esta foto?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancelar',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDelete();
            },
            child: Text(
              'Eliminar',
              style: TextStyle(color: AppColors.accentCoral),
            ),
          ),
        ],
      ),
    );
  }
}
