import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/exceptions/exceptions.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../models/report_model.dart';

/// Reusable bottom sheet for submitting reports.
class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.ref,
    required this.reportType,
    required this.targetId,
  });

  final WidgetRef ref;
  final ReportType reportType;
  final int targetId;

  /// Show the report bottom sheet.
  static void show(
    BuildContext context, {
    required WidgetRef ref,
    required ReportType reportType,
    required int targetId,
  }) {
    final colors = AppColors.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ReportSheet(
        ref: ref,
        reportType: reportType,
        targetId: targetId,
      ),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  ReportReason? _selectedReason;
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  static const _reasons = [
    (ReportReason.harassment, 'Acoso', LucideIcons.shieldAlert),
    (ReportReason.spam, 'Spam', LucideIcons.mailWarning),
    (ReportReason.inappropriate, 'Contenido inapropiado', LucideIcons.eyeOff),
    (ReportReason.fake, 'Perfil falso', LucideIcons.userX),
    (ReportReason.other, 'Otro', LucideIcons.moreHorizontal),
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedReason == null) return;
    setState(() => _isSubmitting = true);

    try {
      final api = widget.ref.read(apiClientProvider);
      await api.submitReport(
        type: widget.reportType,
        targetId: widget.targetId,
        reason: _selectedReason!,
        description: _descriptionController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reporte enviado. Lo revisaremos pronto.',
            style: GoogleFonts.dmSans(color: Colors.white),
          ),
          backgroundColor: AppColors.accentGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ErrorHandler.showError(context, mapError(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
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
              decoration: BoxDecoration(
                color: colors.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title
          Text(
            'Reportar ${widget.reportType.name}',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ayúdanos a mantener SquadUp seguro',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),

          // Reason chips
          Text(
            'Razón',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _reasons.map((r) {
              final isSelected = _selectedReason == r.$1;
              return GestureDetector(
                onTap: () => setState(() => _selectedReason = r.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.accentCoral
                        : colors.bgPage,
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
                      Icon(
                        r.$3,
                        size: 14,
                        color: isSelected
                            ? Colors.white
                            : colors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        r.$2,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Description
          Text(
            'Detalles (opcional)',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: colors.bgPage,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: _descriptionController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Cuéntanos qué pasó...',
                hintStyle: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textPlaceholder,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Submit button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed:
                  _selectedReason != null && !_isSubmitting ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentCoral,
                foregroundColor: Colors.white,
                disabledBackgroundColor: colors.border,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Enviar reporte',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
