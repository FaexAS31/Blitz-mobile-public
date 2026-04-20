import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/photo_upload_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/memory_model.dart';

const _months = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
];

/// Screen for adding a memory to a match.
class AddMemoryScreen extends ConsumerStatefulWidget {
  const AddMemoryScreen({
    super.key,
    required this.matchId,
    this.matchName,
  });

  final int matchId;
  final String? matchName;

  @override
  ConsumerState<AddMemoryScreen> createState() => _AddMemoryScreenState();
}

class _AddMemoryScreenState extends ConsumerState<AddMemoryScreen> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _photoService = PhotoUploadService();
  final _picker = ImagePicker();
  MemoryType _selectedType = MemoryType.photo;
  DateTime _selectedDate = DateTime.now();
  final List<String> _selectedPhotos = [];
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final colors = AppColors.of(context);

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.accentCoral,
              onPrimary: Colors.white,
              surface: colors.bgPage,
              onSurface: colors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _addPhoto() async {
    if (_isUploadingPhoto) return;

    final colors = AppColors.of(context);
    // Show source selection
    final source = await showModalBottomSheet<ImageSource>(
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
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(LucideIcons.camera, color: colors.textSecondary),
              title: Text('Tomar foto', style: GoogleFonts.dmSans(fontSize: 15, color: colors.textPrimary)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: Icon(LucideIcons.image, color: colors.textSecondary),
              title: Text('Elegir de galería', style: GoogleFonts.dmSans(fontSize: 15, color: colors.textPrimary)),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      final xFile = await _picker.pickImage(source: source, maxWidth: 1200, imageQuality: 80);
      if (xFile == null) {
        setState(() => _isUploadingPhoto = false);
        return;
      }

      final file = File(xFile.path);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final result = await _photoService.uploadProfilePhoto(
        file,
        'memory_${widget.matchId}_$timestamp',
        isMainPhoto: false,
      );

      setState(() {
        _selectedPhotos.add(result);
        _isUploadingPhoto = false;
      });
    } catch (e) {
      setState(() => _isUploadingPhoto = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo subir la foto', style: GoogleFonts.dmSans(color: AppColors.textWhite)),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    }
  }

  Future<void> _saveMemory() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Por favor ingresa un título',
            style: GoogleFonts.dmSans(color: AppColors.textWhite),
          ),
          backgroundColor: AppColors.accentCoral,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final api = ref.read(apiClientProvider);
      final matchUrl = '${ApiConstants.baseUrl}/matches/${widget.matchId}/';
      final eventDate =
          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

      await api.createMemory(
        matchUrl: matchUrl,
        memoryType: _selectedType.name,
        title: _titleController.text.trim(),
        eventDate: eventDate,
        notes: _notesController.text.trim(),
        photoUrls: _selectedPhotos,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Recuerdo guardado.',
            style: GoogleFonts.dmSans(color: AppColors.textWhite),
          ),
          backgroundColor: AppColors.accentGreen,
        ),
      );

      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ErrorHandler.showError(context, mapError(e), onRetry: _saveMemory);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Match info
                    _buildMatchInfo(),

                    const SizedBox(height: 24),

                    // Memory type
                    _buildMemoryTypeSection(),

                    const SizedBox(height: 24),

                    // Title
                    _buildTitleSection(),

                    const SizedBox(height: 24),

                    // Date
                    _buildDateSection(),

                    const SizedBox(height: 24),

                    // Photos
                    _buildPhotosSection(),

                    const SizedBox(height: 24),

                    // Notes
                    _buildNotesSection(),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final colors = AppColors.of(context);

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Close button
          GestureDetector(
            onTap: () => context.pop(),
            child: Icon(
              LucideIcons.x,
              size: 24,
              color: colors.textPrimary,
            ),
          ),

          // Title
          Text(
            'Agregar recuerdo',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),

          // Save button
          GestureDetector(
            onTap: _isSaving ? null : _saveMemory,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accentCoral,
                    ),
                  )
                : Text(
                    'Guardar',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentCoral,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchInfo() {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B6B), Color(0xFFF472B6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              LucideIcons.users,
              size: 22,
              color: Colors.white,
            ),
          ),

          const SizedBox(width: 12),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.matchName ?? 'Match #${widget.matchId}',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Agrega un recuerdo para celebrar tu conexión',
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

  Widget _buildMemoryTypeSection() {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de recuerdo',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildTypeChip(MemoryType.photo, LucideIcons.camera, 'Foto'),
            const SizedBox(width: 10),
            _buildTypeChip(MemoryType.meetup, LucideIcons.mapPin, 'Encuentro'),
            const SizedBox(width: 10),
            _buildTypeChip(MemoryType.note, LucideIcons.fileText, 'Nota'),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeChip(MemoryType type, IconData icon, String label) {
    final colors = AppColors.of(context);
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentCoral : colors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.accentCoral : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : colors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleSection() {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Título',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: _titleController,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              color: colors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Dale un título a tu recuerdo...',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 15,
                color: colors.textPlaceholder,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateSection() {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fecha',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _selectDate,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_months[_selectedDate.month - 1]} ${_selectedDate.day}, ${_selectedDate.year}',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    color: colors.textPrimary,
                  ),
                ),
                Icon(
                  LucideIcons.calendar,
                  size: 20,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotosSection() {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Agregar fotos',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
          children: [
            // Add photo button
            GestureDetector(
              onTap: _addPhoto,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.border,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.plus,
                      size: 24,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Añadir',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Loading indicator
            if (_isUploadingPhoto)
              Container(
                width: 80,
                height: 80,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accentIndigo,
                    ),
                  ),
                ),
              ),

            // Uploaded photos
            ..._selectedPhotos.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: CachedNetworkImage(
                        imageUrl: entry.value,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          width: 80,
                          height: 80,
                          color: colors.bgCard,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (_, _, _) => Container(
                          width: 80,
                          height: 80,
                          color: colors.bgCard,
                          child: Icon(LucideIcons.image, color: colors.textSecondary),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedPhotos.removeAt(entry.key));
                        },
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: AppColors.accentCoral,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(LucideIcons.x, size: 12, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Empty placeholders for remaining slots
            if (_selectedPhotos.length < 3 && !_isUploadingPhoto)
              ...List.generate(
                3 - _selectedPhotos.length,
                (index) => Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: Icon(
                      LucideIcons.image,
                      size: 24,
                      color: colors.borderSubtle,
                    ),
                  ),
                ),
              ),
          ],
        ),
        ),
      ],
    );
  }

  Widget _buildNotesSection() {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notas (opcional)',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: _notesController,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              color: colors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Agrega notas sobre este recuerdo...',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 15,
                color: colors.textPlaceholder,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
      ],
    );
  }
}
