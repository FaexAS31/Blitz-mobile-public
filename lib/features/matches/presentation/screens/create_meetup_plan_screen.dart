import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../providers/meetup_plan_providers.dart';

class CreateMeetupPlanScreen extends ConsumerStatefulWidget {
  const CreateMeetupPlanScreen({super.key, required this.matchId});

  final int matchId;

  @override
  ConsumerState<CreateMeetupPlanScreen> createState() =>
      _CreateMeetupPlanScreenState();
}

class _CreateMeetupPlanScreenState
    extends ConsumerState<CreateMeetupPlanScreen> {
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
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
                      'Planear encuentro',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Form
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Title
                  _buildLabel('Título', colors),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _titleController,
                    hint: 'Ej. Café en Blue Bottle',
                    colors: colors,
                  ),

                  const SizedBox(height: 20),

                  // Date & Time
                  _buildLabel('Fecha y hora', colors),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.bgCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.calendar,
                                    size: 18, color: colors.textSecondary),
                                const SizedBox(width: 8),
                                Text(
                                  _selectedDate != null
                                      ? '${_selectedDate!.month}/${_selectedDate!.day}/${_selectedDate!.year}'
                                      : 'Elegir fecha',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    color: _selectedDate != null
                                        ? colors.textPrimary
                                        : colors.textPlaceholder,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: _pickTime,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.bgCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.clock,
                                    size: 18, color: colors.textSecondary),
                                const SizedBox(width: 8),
                                Text(
                                  _selectedTime != null
                                      ? _selectedTime!.format(context)
                                      : 'Elegir hora',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    color: _selectedTime != null
                                        ? colors.textPrimary
                                        : colors.textPlaceholder,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Location name
                  _buildLabel('Nombre del lugar', colors),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _locationController,
                    hint: 'Ej. Blue Bottle Coffee',
                    colors: colors,
                  ),

                  const SizedBox(height: 20),

                  // Address
                  _buildLabel('Dirección (opcional)', colors),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _addressController,
                    hint: 'Ej. Av. Revolución 123, Tijuana',
                    colors: colors,
                  ),

                  const SizedBox(height: 20),

                  // Notes
                  _buildLabel('Notas (opcional)', colors),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _notesController,
                    hint: 'Algo más que compartir...',
                    maxLines: 3,
                    colors: colors,
                  ),
                ],
              ),
            ),

            // Submit button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: GestureDetector(
                onTap: _isSubmitting ? null : _submit,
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
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textWhite,
                            ),
                          )
                        : Text(
                            'Proponer encuentro',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textWhite,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text, AppColorSet colors) {
    return Text(
      text,
      style: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: colors.textSecondary,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required AppColorSet colors,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.dmSans(fontSize: 15, color: colors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.dmSans(
          fontSize: 15,
          color: colors.textPlaceholder,
        ),
        filled: true,
        fillColor: colors.bgCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accentCoral),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (time != null) {
      setState(() => _selectedTime = time);
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Por favor ingresa un título',
              style: GoogleFonts.dmSans(color: Colors.white)),
          backgroundColor: AppColors.accentCoral,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final api = ref.read(apiClientProvider);
      final currentUser = await ref.read(currentUserProvider.future);
      final matchUrl =
          '${ApiConstants.baseUrl}/matches/${widget.matchId}/';

      DateTime? scheduledAt;
      if (_selectedDate != null) {
        final time = _selectedTime ?? TimeOfDay.now();
        scheduledAt = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          time.hour,
          time.minute,
        );
      }

      await api.createMeetupPlan(
        matchUrl: matchUrl,
        proposedByUrl: currentUser?.url ?? '',
        title: title,
        scheduledAt: scheduledAt,
        locationName: _locationController.text.trim(),
        locationAddress: _addressController.text.trim(),
        notes: _notesController.text.trim(),
      );

      // Invalidate to refresh
      ref.invalidate(meetupPlansForMatchProvider(widget.matchId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Plan de encuentro creado!',
                style: GoogleFonts.dmSans(color: Colors.white)),
            backgroundColor: AppColors.accentGreen,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
