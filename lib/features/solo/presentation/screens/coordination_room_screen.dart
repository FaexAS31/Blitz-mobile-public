import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/coordination_websocket_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/activity_tags.dart';
import '../../providers/coordination_providers.dart';
import '../../providers/solo_providers.dart';

/// Real-time coordination room for a Solo Mode match.
/// Allows both users to pick activities, time, zone, and mark ready.
class CoordinationRoomScreen extends ConsumerStatefulWidget {
  const CoordinationRoomScreen({super.key, required this.soloMatchId});

  final int soloMatchId;

  @override
  ConsumerState<CoordinationRoomScreen> createState() =>
      _CoordinationRoomScreenState();
}

class _CoordinationRoomScreenState
    extends ConsumerState<CoordinationRoomScreen> {
  final Set<String> _selectedCategories = {};
  // Canonical time object: { date, start_time, end_time }
  String? _date;
  String? _startTime;
  String? _endTime;
  // Canonical zone object: { name }
  String _zoneName = '';
  final TextEditingController _zoneController = TextEditingController();
  bool _isSaving = false;
  bool _isStarting = false;
  bool _myReady = false;
  bool _partnerReady = false;
  List<String> _partnerCategories = [];
  String? _partnerName;

  StreamSubscription<CoordinationWsEvent>? _wsSub;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    // Defer WebSocket setup to after first build (so ref is available)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _connectWebSocket();
      _loadCoordinationState();
    });
  }

  void _connectWebSocket() {
    final ws =
        ref.read(coordinationWsServiceProvider(widget.soloMatchId));
    ws.connect();

    _wsSub = ws.events.listen((event) {
      if (!mounted) return;
      switch (event) {
        case CoordinationUpdateEvent(:final data):
          _handleCoordinationUpdate(data);
        case PartnerReadyEvent():
          setState(() => _partnerReady = true);
        case BlitzStartedEvent():
          context.go('/blitz');
        case CoordinationConnectionEvent(:final isConnected):
          if (!isConnected) {
            _startPolling();
          } else {
            _pollTimer?.cancel();
          }
        case CoordinationErrorEvent():
          _startPolling();
      }
    });
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _loadCoordinationState();
    });
  }

  Future<void> _loadCoordinationState() async {
    if (!mounted) return;
    try {
      final match = await ref.read(soloMatchDetailProvider(widget.soloMatchId).future);
      if (!mounted) return;
      if (match.coordination == null) return;

      // Extract coordination ID from URL
      final coordId = _extractIdFromUrl(match.coordination!);
      if (coordId == null) return;

      final coord = await ref.read(apiClientProvider).getCoordination(coordId);
      if (!mounted) return;

      // Determine if current user is user A or B
      final currentUser = await ref.read(currentUserProvider.future);
      if (!mounted) return;
      final isUserA = match.userA == currentUser?.url;

      final myCategories = isUserA ? coord.userACategories : coord.userBCategories;
      final myTime = isUserA ? coord.userATime : coord.userBTime;
      final myZone = isUserA ? coord.userAZone : coord.userBZone;
      final myReady = isUserA ? coord.userAReady : coord.userBReady;

      setState(() {
        _partnerReady = isUserA ? coord.userBReady : coord.userAReady;
        _partnerCategories =
            isUserA ? coord.userBCategories : coord.userACategories;
        _myReady = myReady;

        // Only overwrite local selection if user hasn't touched it yet.
        if (_selectedCategories.isEmpty && myCategories.isNotEmpty) {
          _selectedCategories.addAll(myCategories);
        }
        if (myTime != null) {
          _date ??= myTime['date'] as String?;
          _startTime ??= myTime['start_time'] as String?;
          _endTime ??= myTime['end_time'] as String?;
        }
        if (myZone != null && _zoneName.isEmpty) {
          final n = myZone['name'] as String?;
          if (n != null && n.isNotEmpty) {
            _zoneName = n;
            _zoneController.text = n;
          }
        }
      });
    } catch (_) {
      // Silently fail polling
    }
  }

  void _handleCoordinationUpdate(Map<String, dynamic> data) {
    if (!mounted) return;
    // Partner readiness may arrive as explicit flag or full snapshot.
    final partnerReady = data['partner_ready'] as bool?;
    if (partnerReady != null) {
      setState(() => _partnerReady = partnerReady);
    }
    // Any coordination_update refreshes the full state from backend
    // so both sides stay in sync (categories, ready, etc.).
    _loadCoordinationState();
  }

  int? _extractIdFromUrl(String url) {
    final segments = Uri.parse(url).pathSegments;
    for (int i = segments.length - 1; i >= 0; i--) {
      final id = int.tryParse(segments[i]);
      if (id != null) return id;
    }
    return null;
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _pollTimer?.cancel();
    _zoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgPage,
      appBar: AppBar(
        backgroundColor: colors.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Coordinando...',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Icon(LucideIcons.zap, size: 18, color: AppColors.accentCoral),
          ],
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Activity selection
            _buildSectionHeader('Categorías', LucideIcons.grid, colors),
            const SizedBox(height: 12),
            _buildActivityGrid(colors),
            if (_partnerCategories.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildPartnerCategories(colors),
            ],

            const SizedBox(height: 28),

            // Time preference (date + start/end time)
            _buildSectionHeader('Horario', LucideIcons.clock, colors),
            const SizedBox(height: 12),
            _buildTimeInputs(colors),

            const SizedBox(height: 28),

            // Zone preference
            _buildSectionHeader('Zona / Ubicación', LucideIcons.mapPin, colors),
            const SizedBox(height: 12),
            _buildZoneInput(colors),

            const SizedBox(height: 28),

            // Ready indicators
            _buildReadyIndicators(colors),

            const SizedBox(height: 24),

            // Action buttons
            _buildActionButtons(colors),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
      String title, IconData icon, AppColorSet colors) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.accentCoral),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildActivityGrid(AppColorSet colors) {
    final tags = ActivityTags.all;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.9,
      ),
      itemCount: tags.length,
      itemBuilder: (context, index) {
        final tag = tags[index];
        final isSelected = _selectedCategories.contains(tag.id);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedCategories.remove(tag.id);
              } else {
                _selectedCategories.add(tag.id);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.accentCoral.withValues(alpha: 0.15)
                  : colors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color:
                    isSelected ? AppColors.accentCoral : colors.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(tag.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(height: 4),
                Text(
                  tag.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 10,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.accentCoral
                        : colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isSelected)
                  Icon(LucideIcons.check, size: 12, color: AppColors.accentCoral),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPartnerCategories(AppColorSet colors) {
    final name = _partnerName ?? 'Partner';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$name eligió:',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _partnerCategories.map((cat) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  cat,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: colors.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeInputs(AppColorSet colors) {
    return Row(
      children: [
        // Date picker
        Expanded(
          child: _buildPickerTile(
            label: 'Fecha',
            value: _date,
            placeholder: 'Fecha',
            icon: LucideIcons.calendar,
            colors: colors,
            onTap: _pickDate,
          ),
        ),
        const SizedBox(width: 8),
        // Start time picker
        Expanded(
          child: _buildPickerTile(
            label: 'Inicio',
            value: _startTime,
            placeholder: 'Inicio',
            icon: LucideIcons.clock,
            colors: colors,
            onTap: () => _pickTimeFor(isStart: true),
          ),
        ),
        const SizedBox(width: 8),
        // End time picker
        Expanded(
          child: _buildPickerTile(
            label: 'Fin',
            value: _endTime,
            placeholder: 'Fin',
            icon: LucideIcons.clock,
            colors: colors,
            onTap: () => _pickTimeFor(isStart: false),
          ),
        ),
      ],
    );
  }

  Widget _buildPickerTile({
    required String label,
    required String? value,
    required String placeholder,
    required IconData icon,
    required AppColorSet colors,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 11,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: value != null
                          ? colors.textPrimary
                          : colors.textPlaceholder,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, size: 14, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date != null && mounted) {
      setState(() {
        _date =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickTimeFor({required bool isStart}) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null && mounted) {
      final formatted =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isStart) {
          _startTime = formatted;
        } else {
          _endTime = formatted;
        }
      });
    }
  }

  Widget _buildZoneInput(AppColorSet colors) {
    return TextField(
      controller: _zoneController,
      onChanged: (value) => _zoneName = value,
      style: GoogleFonts.dmSans(fontSize: 14, color: colors.textPrimary),
      decoration: InputDecoration(
        hintText: 'ej., Centro, Zona Río...',
        hintStyle: GoogleFonts.dmSans(
          fontSize: 14,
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
          borderSide: const BorderSide(color: AppColors.accentCoral, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildReadyIndicators(AppColorSet colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildReadyAvatar('Tú', _myReady, colors),
        const SizedBox(width: 24),
        Icon(
          LucideIcons.zap,
          size: 20,
          color: (_myReady && _partnerReady)
              ? AppColors.accentGreen
              : colors.textPlaceholder,
        ),
        const SizedBox(width: 24),
        _buildReadyAvatar('Partner', _partnerReady, colors),
      ],
    );
  }

  Widget _buildReadyAvatar(String label, bool isReady, AppColorSet colors) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: isReady
                ? AppColors.accentGreen.withValues(alpha: 0.15)
                : colors.bgCard,
            shape: BoxShape.circle,
            border: Border.all(
              color: isReady ? AppColors.accentGreen : colors.border,
              width: 2,
            ),
          ),
          child: Icon(
            isReady ? LucideIcons.check : LucideIcons.clock,
            size: 22,
            color: isReady ? AppColors.accentGreen : colors.textPlaceholder,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(AppColorSet colors) {
    if (_myReady && _partnerReady) {
      // Both ready — show Start Blitz
      return GestureDetector(
        onTap: _isStarting ? null : _startBlitz,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.gradientStart, AppColors.gradientEnd],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: _isStarting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.zap,
                          size: 20, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        'Iniciar Blitz',
                        style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }

    // Two separate buttons: "Guardar preferencias" (secondary) + "Estoy Listo" (primary green)
    return Column(
      children: [
        // Save preferences (secondary)
        GestureDetector(
          onTap: _isSaving ? null : _savePreferences,
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
            ),
            child: Center(
              child: _isSaving
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colors.textSecondary,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.save,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Guardar preferencias',
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),

        if (!_myReady) ...[
          const SizedBox(height: 12),

          // Mark ready (primary green)
          GestureDetector(
            onTap: (_isSaving || _selectedCategories.isEmpty) ? null : _markReady,
            child: Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                color: _selectedCategories.isNotEmpty
                    ? AppColors.accentGreen
                    : colors.border.withAlpha(80),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.check,
                      size: 20,
                      color: _selectedCategories.isNotEmpty
                          ? Colors.white
                          : colors.textPlaceholder,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Estoy Listo',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _selectedCategories.isNotEmpty
                            ? Colors.white
                            : colors.textPlaceholder,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<int?> _getCoordId() async {
    final match =
        await ref.read(soloMatchDetailProvider(widget.soloMatchId).future);
    if (match.coordination == null) return null;
    return _extractIdFromUrl(match.coordination!);
  }

  Map<String, String>? _buildTimeObj() {
    if (_date == null && _startTime == null && _endTime == null) return null;
    return {
      if (_date != null) 'date': _date!,
      if (_startTime != null) 'start_time': _startTime!,
      if (_endTime != null) 'end_time': _endTime!,
    };
  }

  Map<String, String>? _buildZoneObj() {
    if (_zoneName.isEmpty) return null;
    return {'name': _zoneName};
  }

  Future<void> _savePreferences() async {
    setState(() => _isSaving = true);

    try {
      final coordId = await _getCoordId();
      if (coordId == null) {
        _showError('No se encontró la coordinación');
        return;
      }

      await ref.read(coordinationNotifierProvider.notifier).updatePreferences(
            coordId: coordId,
            categories: _selectedCategories.toList(),
            time: _buildTimeObj(),
            zone: _buildZoneObj(),
          );

      await _loadCoordinationState();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Preferencias guardadas',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentGreen,
          ),
        );
      }
    } catch (e) {
      _showError(_friendlyError(e, 'No se pudieron guardar las preferencias'));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _markReady() async {
    if (_selectedCategories.isEmpty) return;
    setState(() => _isSaving = true);

    try {
      final coordId = await _getCoordId();
      if (coordId == null) {
        _showError('No se encontró la coordinación');
        return;
      }

      final notifier = ref.read(coordinationNotifierProvider.notifier);

      // Save preferences first (rethrows on failure), then mark ready.
      await notifier.updatePreferences(
        coordId: coordId,
        categories: _selectedCategories.toList(),
        time: _buildTimeObj(),
        zone: _buildZoneObj(),
      );

      await notifier.markReady(coordId);

      // Trust backend: refresh full state (sets _myReady and partner state).
      await _loadCoordinationState();
    } catch (e) {
      _showError(_friendlyError(e, 'No se pudo marcar como listo'));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _startBlitz() async {
    setState(() => _isStarting = true);

    try {
      final match =
          await ref.read(soloMatchDetailProvider(widget.soloMatchId).future);
      if (match.coordination == null) {
        _showError('No se encontró la coordinación');
        return;
      }

      final coordId = _extractIdFromUrl(match.coordination!);
      if (coordId == null) {
        _showError('Coordinación inválida');
        return;
      }

      await ref.read(coordinationNotifierProvider.notifier).startBlitz(coordId);

      if (mounted) {
        context.go('/blitz');
      }
    } catch (e) {
      _showError(_friendlyError(e, 'No se pudo iniciar el Blitz'));
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.accentCoral,
        content: Text(
          message,
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
      ),
    );
  }

  String _friendlyError(Object err, String fallback) {
    final s = err.toString();
    if (s.contains('404')) return 'La coordinación ya no existe.';
    if (s.contains('403')) return 'No eres parte de esta coordinación.';
    if (s.contains('400') && s.contains('no longer active')) {
      return 'La coordinación expiró. Crea una nueva conexión.';
    }
    return fallback;
  }
}
