import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/activity_tags.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/member_avatar_stack.dart';
import '../../providers/blitz_providers.dart';
import '../widgets/duration_slider.dart';

/// Modal popup for activating a Blitz session.
/// Shows group selection, duration slider, and activity note input.
class BlitzPopup extends ConsumerStatefulWidget {
  const BlitzPopup({super.key});

  /// Shows the Blitz popup as a modal bottom sheet.
  static Future<BlitzModel?> show(BuildContext context) {
    return showModalBottomSheet<BlitzModel?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const BlitzPopup(),
    );
  }

  @override
  ConsumerState<BlitzPopup> createState() => _BlitzPopupState();
}

class _BlitzPopupState extends ConsumerState<BlitzPopup> {
  String? _selectedGroupUrl;
  ActivityTag? _selectedActivity;
  int _durationMinutes = 60;
  bool _isActivating = false;
  bool _showAdvanced = false;

  /// Quick preset durations for fast selection
  static const List<({int minutes, String label})> _presets = [
    (minutes: 30, label: '30m'),
    (minutes: 60, label: '1hr'),
    (minutes: 120, label: '2hr'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final groupsAsync = ref.watch(groupsWithLeaderStatusProvider);

    return Container(
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Iniciar Blitz',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Selecciona un grupo para ir EN VIVO. Solo los grupos donde eres Líder pueden activarse.',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // Activity selection
              Text(
                '¿Qué quieres hacer?',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _buildActivitySelector(),

              const SizedBox(height: 24),

              // Group selection
              Text(
                'Seleccionar grupo',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              groupsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(color: AppColors.accentCoral),
                  ),
                ),
                error: (_, _) => _buildError('No se pudieron cargar los grupos'),
                data: (groups) {
                  if (groups.isEmpty) {
                    return _buildEmptyGroups();
                  }
                  return Column(
                    children: groups.map((g) => _buildGroupOption(g)).toList(),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Quick duration presets
              Text(
                'Duración',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: _presets.map((preset) {
                  final isSelected = _durationMinutes == preset.minutes;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: preset != _presets.last ? 10 : 0,
                      ),
                      child: GestureDetector(
                        onTap: () => setState(() => _durationMinutes = preset.minutes),
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: isSelected ? null : colors.bgCard,
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? null
                                : Border.all(color: colors.border, width: 1),
                          ),
                          child: Center(
                            child: Text(
                              preset.label,
                              style: GoogleFonts.dmSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? AppColors.textWhite
                                    : colors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              // Advanced config toggle
              GestureDetector(
                onTap: () => setState(() => _showAdvanced = !_showAdvanced),
                child: Row(
                  children: [
                    Icon(
                      _showAdvanced ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ajustar duración',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Advanced section (collapsed by default)
              if (_showAdvanced) ...[
                const SizedBox(height: 16),

                // Duration slider for fine-tuning
                DurationSlider(
                  value: _durationMinutes,
                  onChanged: (val) => setState(() => _durationMinutes = val),
                ),
              ],

              const SizedBox(height: 24),

              // Activate button
              GestureDetector(
                onTap: _selectedGroupUrl == null || _selectedActivity == null || _isActivating
                    ? null
                    : _activateBlitz,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: (_selectedGroupUrl == null || _selectedActivity == null)
                        ? null
                        : const LinearGradient(
                            colors: [AppColors.gradientStart, AppColors.gradientEnd],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    color: (_selectedGroupUrl == null || _selectedActivity == null) ? colors.bgCard : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isActivating)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textWhite,
                          ),
                        )
                      else ...[
                        Icon(
                          LucideIcons.zap,
                          size: 20,
                          color: (_selectedGroupUrl == null || _selectedActivity == null)
                              ? colors.textPlaceholder
                              : AppColors.textWhite,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _selectedActivity != null
                              ? '¡Vamos a ${_selectedActivity!.label}!'
                              : 'Activar Blitz',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: (_selectedGroupUrl == null || _selectedActivity == null)
                                ? colors.textPlaceholder
                                : AppColors.textWhite,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupOption(({GroupModel group, bool isLeader}) data) {
    final colors = AppColors.of(context);
    final group = data.group;
    final isLeader = data.isLeader;
    final isSelected = _selectedGroupUrl == group.url;

    return GestureDetector(
      onTap: isLeader ? () => setState(() => _selectedGroupUrl = group.url) : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: AppColors.accentCoral, width: 2)
              : null,
        ),
        child: Row(
          children: [
            // Member photo avatars
            group.url != null
                ? GroupMemberAvatars(
                    groupUrl: group.url!,
                    size: 36,
                    overlap: 20,
                    maxDisplay: 2,
                    memberCount: group.memberCount,
                  )
                : const SizedBox(width: 36, height: 36),
            const SizedBox(width: 14),
            // Group info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isLeader
                          ? colors.textPrimary
                          : colors.textPlaceholder,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${group.memberCount} miembros',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: isLeader
                              ? colors.textSecondary
                              : colors.textPlaceholder,
                        ),
                      ),
                      if (!isLeader) ...[
                        Text(
                          ' • No eres líder',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: colors.textPlaceholder,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Selection indicator or lock icon
            if (isLeader)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.accentCoral : Colors.transparent,
                  shape: BoxShape.circle,
                  border: isSelected
                      ? null
                      : Border.all(color: colors.border, width: 2),
                ),
                child: isSelected
                    ? Container(
                        margin: const EdgeInsets.all(7),
                        decoration: const BoxDecoration(
                          color: AppColors.textWhite,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              )
            else
              Icon(
                LucideIcons.lock,
                size: 18,
                color: colors.textPlaceholder,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyGroups() {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            LucideIcons.users,
            size: 40,
            color: colors.textPlaceholder,
          ),
          const SizedBox(height: 12),
          Text(
            'Sin grupos aún',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Crea un grupo primero para iniciar un Blitz',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: colors.badgeCoral,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            LucideIcons.alertCircle,
            size: 40,
            color: AppColors.accentCoral,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: AppColors.accentCoral,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySelector() {
    final colors = AppColors.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ActivityTags.all.map((tag) {
        final isSelected = _selectedActivity?.id == tag.id;
        return GestureDetector(
          onTap: () => setState(() => _selectedActivity = tag),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? tag.color : colors.bgCard,
              borderRadius: BorderRadius.circular(20),
              border: isSelected
                  ? null
                  : Border.all(color: colors.border, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tag.emoji,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(width: 6),
                Text(
                  tag.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _activateBlitz() async {
    if (_selectedGroupUrl == null || _selectedActivity == null) return;

    // Check if user has completed profile with interests
    final profile = await ref.read(currentProfileProvider.future);
    if (profile == null || profile.interests.isEmpty) {
      if (!mounted) return;
      _showProfileRequiredDialog();
      return;
    }

    setState(() => _isActivating = true);

    try {
      final blitz = await ref.read(blitzNotifierProvider.notifier).activateBlitz(
            groupUrl: _selectedGroupUrl!,
            durationMinutes: _durationMinutes,
            activityNote: _selectedActivity!.id,
          );

      if (mounted) {
        Navigator.pop(context, blitz);
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e), onRetry: _activateBlitz);
      }
    } finally {
      if (mounted) {
        setState(() => _isActivating = false);
      }
    }
  }

  void _showProfileRequiredDialog() {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.badgeCoral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                LucideIcons.userCircle,
                color: AppColors.accentCoral,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Completar perfil',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Text(
          'Agrega tus intereses para que otros grupos encuentren cosas en común contigo durante el Blitz.',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: colors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Después',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop(); // Close Blitz popup
              context.push('/profile-setup');
            },
            child: Text(
              'Agregar intereses',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
