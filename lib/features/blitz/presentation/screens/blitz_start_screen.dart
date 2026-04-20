import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/getting_started_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/constants/activity_tags.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/member_avatar_stack.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import '../../providers/blitz_providers.dart';

/// Full-screen Blitz activation page shown in the Blitz tab
/// when no session is active.
class BlitzStartScreen extends ConsumerStatefulWidget {
  const BlitzStartScreen({super.key});

  @override
  ConsumerState<BlitzStartScreen> createState() => _BlitzStartScreenState();
}

class _BlitzStartScreenState extends ConsumerState<BlitzStartScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedGroupUrl;
  final Set<String> _selectedActivities = {};
  int _durationMinutes = 30;
  int _minOpponentSize = 2;
  int? _maxOpponentSize;
  String _swipeMode = 'leader';
  bool _isActivating = false;
  bool _showScrollHint = true;
  late AnimationController _pulseController;
  late ScrollController _scrollController;

  static const List<({int minutes, String label, String desc})> _presets = [
    (minutes: 30, label: '30 min', desc: 'Rápido'),
    (minutes: 60, label: '1 hora', desc: 'Estándar'),
    (minutes: 180, label: '3 horas', desc: 'Extendido'),
    (minutes: 1440, label: '1 día', desc: '24 horas'),
    (minutes: 4320, label: '3 días', desc: '72 horas'),
    (minutes: 10080, label: '7 días', desc: '1 semana'),
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scrollController = ScrollController()
      ..addListener(() {
        if (_scrollController.offset > 40 && _showScrollHint) {
          setState(() => _showScrollHint = false);
        } else if (_scrollController.offset <= 40 && !_showScrollHint) {
          setState(() => _showScrollHint = true);
        }
      });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _canActivate =>
      _selectedGroupUrl != null && _selectedActivities.isNotEmpty && !_isActivating;

  /// Whether the currently selected group is a Solo Mode duo.
  bool _isSoloGroupSelected = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final groupsAsync = ref.watch(userGroupsProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Gradient header
              SliverToBoxAdapter(child: _buildHeader()),

              // Content
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // 1. Group selection (first)
                    Text(
                      'Selecciona tu grupo',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Elige qué grupo sale en vivo',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    groupsAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: CircularProgressIndicator(
                              color: AppColors.accentCoral),
                        ),
                      ),
                      error: (_, _) => _buildNoGroups(),
                      data: (groups) {
                        if (groups.isEmpty) return _buildNoGroups();
                        return Column(
                          children: [
                            ...groups.map((g) => _buildGroupCard(g)),
                            const SizedBox(height: 16),
                            _buildSoloModeCard(),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 32),

                    // 2. Activity intention (multi-select)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '¿Qué quieren hacer?',
                              style: GoogleFonts.bricolageGrotesque(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Selecciona una o más actividades',
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              if (_selectedActivities.length == ActivityTags.all.length) {
                                _selectedActivities.clear();
                              } else {
                                _selectedActivities.addAll(
                                  ActivityTags.all.map((t) => t.id),
                                );
                              }
                            });
                          },
                          child: Text(
                            _selectedActivities.length == ActivityTags.all.length
                                ? 'Deseleccionar'
                                : 'Seleccionar todas',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentCoral,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildActivityGrid(),

                    // 3. Group size selector (hidden for Solo Mode groups)
                    if (!_isSoloGroupSelected) ...[
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tamaño del grupo oponente',
                              style: GoogleFonts.bricolageGrotesque(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          if (!ref.watch(planFeaturesProvider).hasFeature('advanced_filters'))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Premium',
                                style: GoogleFonts.dmSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Filtra por cuántos miembros tiene el otro grupo',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildGatedSizeSelector(colors, ref),
                    ],

                    const SizedBox(height: 32),

                    // 4. Duration
                    Text(
                      '¿Cuánto tiempo?',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDurationSelector(),

                    // 5. Swipe mode (hidden for Solo Mode — auto leader)
                    if (!_isSoloGroupSelected) ...[
                      const SizedBox(height: 32),
                      Text(
                        'Modo de swipe',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSwipeModeSelector(colors),
                    ],

                    // Solo Mode info banner
                    if (_isSoloGroupSelected) ...[
                      const SizedBox(height: 32),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.badgeCoral,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.accentCoral.withAlpha(60),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.accentCoral.withAlpha(30),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                LucideIcons.heartHandshake,
                                size: 20,
                                color: AppColors.accentCoral,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Blitz Solo Mode',
                                    style: GoogleFonts.bricolageGrotesque(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accentCoral,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ambos aceptaron conectar. Elige actividad y duración para iniciar.',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 12,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),

          // Scroll hint at bottom edge
          _buildScrollHint(colors),
        ],
      ),

      // Floating Go Live button
      bottomSheet: _buildGoLiveButton(),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 24,
        right: 24,
        bottom: 32,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final scale = 1.0 + (_pulseController.value * 0.15);
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(40),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        LucideIcons.zap,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
              // Status indicator
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.accentGreen,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentGreen.withAlpha(120),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Listo',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Iniciar Blitz',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sal EN VIVO y descubre grupos cerca\nlistos para encontrarse ahora.',
            style: GoogleFonts.dmSans(
              fontSize: 15,
              height: 1.5,
              color: Colors.white.withAlpha(200),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityGrid() {
    final colors = AppColors.of(context);
    final tags = ActivityTags.all;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemCount: tags.length,
      itemBuilder: (context, index) {
        final tag = tags[index];
        final isSelected = _selectedActivities.contains(tag.id);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedActivities.remove(tag.id);
              } else {
                _selectedActivities.add(tag.id);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected ? tag.color : colors.bgCard,
              borderRadius: BorderRadius.circular(18),
              border: isSelected
                  ? Border.all(color: tag.color, width: 2)
                  : Border.all(color: colors.border, width: 1),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: tag.color.withAlpha(70),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        tag.emoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tag.label,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.check,
                        size: 12,
                        color: tag.color,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGatedSizeSelector(AppColorSet colors, WidgetRef ref) {
    final hasAdvancedFilters = ref.watch(planFeaturesProvider).hasFeature('advanced_filters');
    if (hasAdvancedFilters) {
      return _buildSizeSelector(colors);
    }
    return GestureDetector(
      onTap: () => UpgradePromptSheet.show(context, 'advanced_filters'),
      child: AbsorbPointer(
        child: Opacity(
          opacity: 0.5,
          child: _buildSizeSelector(colors),
        ),
      ),
    );
  }

  Widget _buildSizeSelector(AppColorSet colors) {
    return Column(
      children: [
        // Min size
        Row(
          children: [
            SizedBox(
              width: 70,
              child: Text(
                'Mín',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: _minOpponentSize.toDouble(),
                min: 2,
                max: 10,
                divisions: 8,
                activeColor: AppColors.accentCoral,
                label: '$_minOpponentSize',
                onChanged: (val) {
                  setState(() {
                    _minOpponentSize = val.round();
                    if (_maxOpponentSize != null &&
                        _maxOpponentSize! < _minOpponentSize) {
                      _maxOpponentSize = _minOpponentSize;
                    }
                  });
                },
              ),
            ),
            SizedBox(
              width: 30,
              child: Text(
                '$_minOpponentSize',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        // Max size
        Row(
          children: [
            SizedBox(
              width: 70,
              child: Text(
                'Máx',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: (_maxOpponentSize ?? 11).toDouble(),
                min: 2,
                max: 11, // 11 = "No limit"
                divisions: 9,
                activeColor: AppColors.accentCoral,
                label: _maxOpponentSize == null ? 'Sin límite' : '$_maxOpponentSize',
                onChanged: (val) {
                  setState(() {
                    final rounded = val.round();
                    _maxOpponentSize = rounded > 10 ? null : rounded;
                    if (_maxOpponentSize != null &&
                        _maxOpponentSize! < _minOpponentSize) {
                      _maxOpponentSize = _minOpponentSize;
                    }
                  });
                },
              ),
            ),
            SizedBox(
              width: 50,
              child: Text(
                _maxOpponentSize == null ? 'N/A' : '$_maxOpponentSize',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScrollHint(AppColorSet colors) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 90, // just above the Go Blitz button
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _showScrollHint ? 1.0 : 0.0,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.bgPage.withAlpha(0),
                  colors.bgPage.withAlpha(200),
                  colors.bgPage,
                ],
              ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.chevronDown,
                    size: 18,
                    color: colors.textPlaceholder,
                  ),
                  Text(
                    'Desliza para ver más',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color: colors.textPlaceholder,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupCard(GroupModel group) {
    final colors = AppColors.of(context);
    final isSelected = _selectedGroupUrl == group.url;

    final isSolo = group.isSoloGroup;

    return GestureDetector(
      onTap: () => setState(() {
        _selectedGroupUrl = group.url;
        _isSoloGroupSelected = isSolo;
        if (isSolo) {
          _swipeMode = 'leader';
        }
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentCoral.withAlpha(8) : colors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.accentCoral : colors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.accentCoral.withAlpha(20),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Member photo avatars
            group.url != null
                ? GroupMemberAvatars(
                    groupUrl: group.url!,
                    size: 36,
                    overlap: 16,
                    maxDisplay: 3,
                    memberCount: group.memberCount,
                    borderColor: isSelected
                        ? AppColors.accentCoral.withAlpha(8)
                        : colors.bgCard,
                  )
                : const SizedBox(width: 36, height: 36),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          group.name,
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isSolo) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.badgeCoral,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.heartHandshake,
                                size: 11,
                                color: AppColors.accentCoral,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Solo',
                                style: GoogleFonts.dmSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentCoral,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${group.memberCount} miembros',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Selection indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accentCoral : Colors.transparent,
                shape: BoxShape.circle,
                border: isSelected
                    ? null
                    : Border.all(color: colors.border, width: 2),
              ),
              child: isSelected
                  ? const Icon(LucideIcons.check,
                      size: 16, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationSelector() {
    final colors = AppColors.of(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: _presets.length,
      itemBuilder: (context, index) {
        final preset = _presets[index];
        final isSelected = _durationMinutes == preset.minutes;
        return GestureDetector(
          onTap: () => setState(() => _durationMinutes = preset.minutes),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? const LinearGradient(
                      colors: [
                        AppColors.gradientStart,
                        AppColors.gradientEnd
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isSelected ? null : colors.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: isSelected
                  ? null
                  : Border.all(color: colors.border, width: 1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  preset.label,
                  style: GoogleFonts.bricolageGrotesque(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  preset.desc,
                  style: GoogleFonts.dmSans(
                    fontSize: 10,
                    color: isSelected
                        ? Colors.white.withAlpha(180)
                        : colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSwipeModeSelector(AppColorSet colors) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _swipeMode = 'leader'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: _swipeMode == 'leader'
                    ? const LinearGradient(
                        colors: [
                          AppColors.gradientStart,
                          AppColors.gradientEnd,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: _swipeMode == 'leader' ? null : colors.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: _swipeMode == 'leader'
                    ? null
                    : Border.all(color: colors.border, width: 1),
              ),
              child: Column(
                children: [
                  Icon(
                    LucideIcons.crown,
                    size: 22,
                    color: _swipeMode == 'leader'
                        ? Colors.white
                        : colors.textSecondary,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Líder',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _swipeMode == 'leader'
                          ? Colors.white
                          : colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tú decides por el grupo',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color: _swipeMode == 'leader'
                          ? Colors.white.withAlpha(180)
                          : colors.textSecondary,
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
            onTap: () => setState(() => _swipeMode = 'democratic'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: _swipeMode == 'democratic'
                    ? const LinearGradient(
                        colors: [
                          AppColors.gradientStart,
                          AppColors.gradientEnd,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: _swipeMode == 'democratic' ? null : colors.bgCard,
                borderRadius: BorderRadius.circular(14),
                border: _swipeMode == 'democratic'
                    ? null
                    : Border.all(color: colors.border, width: 1),
              ),
              child: Column(
                children: [
                  Icon(
                    LucideIcons.users,
                    size: 22,
                    color: _swipeMode == 'democratic'
                        ? Colors.white
                        : colors.textSecondary,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Democrático',
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _swipeMode == 'democratic'
                          ? Colors.white
                          : colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'El grupo vota cada like',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color: _swipeMode == 'democratic'
                          ? Colors.white.withAlpha(180)
                          : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGettingStartedChecklist() {
    final colors = AppColors.of(context);
    final state = ref.watch(gettingStartedProvider);

    if (state.isComplete) return const SizedBox.shrink();

    final steps = [
      (
        done: state.hasCompletedProfile,
        icon: LucideIcons.userCheck,
        label: 'Completa tu perfil',
        subtitle: 'Agrega intereses para que los grupos te encuentren',
        route: '/profile-setup',
      ),
      (
        done: state.hasFriends,
        icon: LucideIcons.userPlus,
        label: 'Agrega un amigo',
        subtitle: 'Conecta con gente que conoces',
        route: '/friends',
      ),
      (
        done: state.hasGroups,
        icon: LucideIcons.users,
        label: 'Crea un grupo',
        subtitle: 'Necesitas un grupo para iniciar un Blitz',
        route: '/groups/create',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Primeros pasos',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accentIndigo.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${state.completedSteps}/3',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentIndigo,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...steps.map((step) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: step.done ? null : () => context.push(step.route),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: step.done
                        ? AppColors.accentGreen.withAlpha(10)
                        : colors.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: step.done
                          ? AppColors.accentGreen.withAlpha(60)
                          : colors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: step.done
                              ? AppColors.accentGreen.withAlpha(30)
                              : AppColors.accentIndigo.withAlpha(20),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          step.done ? LucideIcons.check : step.icon,
                          size: 18,
                          color: step.done
                              ? AppColors.accentGreen
                              : AppColors.accentIndigo,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.label,
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: step.done
                                    ? colors.textSecondary
                                    : colors.textPrimary,
                                decoration: step.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (!step.done) ...[
                              const SizedBox(height: 2),
                              Text(
                                step.subtitle,
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!step.done)
                        Icon(
                          LucideIcons.chevronRight,
                          size: 18,
                          color: colors.textPlaceholder,
                        ),
                    ],
                  ),
                ),
              ),
            )),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSoloModeCard() {
    return Column(
      children: [
        GestureDetector(
          onTap: () => context.push('/solo'),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gradientStart, AppColors.gradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentCoral.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(LucideIcons.compass,
                      color: Colors.white, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Solo Mode',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Descubre personas cerca y empiecen un Blitz juntos',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: Colors.white.withAlpha(200),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight,
                    color: Colors.white70, size: 22),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => context.push('/solo/connections'),
          child: Text(
            'Ver mis conexiones',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.accentCoral,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.accentCoral,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoGroups() {
    final colors = AppColors.of(context);
    return Column(
      children: [
        // Getting started checklist for new users
        _buildGettingStartedChecklist(),
        // Solo Mode card (always visible)
        _buildSoloModeCard(),
        const SizedBox(height: 16),
        // Original "Create Group" card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.badgeCoral.withAlpha(120),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.users,
                    color: AppColors.accentCoral, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                'Sin grupos aún',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Crea un grupo para iniciar una sesión de Blitz',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => context.push('/groups/create'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.accentCoral,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Crear grupo',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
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

  Widget _buildGoLiveButton() {
    // Dynamic button text based on selection state
    final String buttonText;
    if (_isSoloGroupSelected) {
      if (_selectedActivities.length == 1) {
        final tag = ActivityTags.byId(_selectedActivities.first);
        buttonText = tag != null ? '¡A ${tag.label} juntos!' : 'Iniciar Blitz Duo';
      } else if (_selectedActivities.isNotEmpty) {
        buttonText = 'Iniciar Blitz Duo';
      } else {
        buttonText = 'Iniciar Blitz Duo';
      }
    } else if (_selectedActivities.length == 1) {
      final tag = ActivityTags.byId(_selectedActivities.first);
      buttonText = tag != null ? '¡A ${tag.label}!' : 'Iniciar Blitz';
    } else if (_selectedActivities.length > 1) {
      buttonText = 'Iniciar Blitz (${_selectedActivities.length})';
    } else {
      buttonText = 'Iniciar Blitz';
    }

    final colors = AppColors.of(context);
    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).padding.bottom + 16,
        top: 16,
      ),
      decoration: BoxDecoration(
        color: colors.bgPage,
        border: Border(
          top: BorderSide(color: colors.border.withAlpha(80)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AbsorbPointer(
            absorbing: _isActivating,
            child: GestureDetector(
            onTap: _canActivate ? _activateBlitz : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              height: 60,
              decoration: BoxDecoration(
                gradient: _canActivate
                    ? const LinearGradient(
                        colors: [Color(0xFFFF4D6A), Color(0xFFFF8A50)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                    : null,
                color: _canActivate ? null : colors.border.withAlpha(80),
                borderRadius: BorderRadius.circular(20),
                boxShadow: _canActivate
                    ? [
                        BoxShadow(
                          color: const Color(0xFFFF4D6A).withAlpha(90),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: const Color(0xFFFF8A50).withAlpha(50),
                          blurRadius: 40,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isActivating)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  else ...[
                    Icon(
                      LucideIcons.zap,
                      size: 24,
                      color: _canActivate
                          ? Colors.white
                          : colors.textPlaceholder,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      buttonText,
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                        color: _canActivate
                            ? Colors.white
                            : colors.textPlaceholder,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ),
          if (!_canActivate && !_isActivating) ...[
            const SizedBox(height: 8),
            Text(
              _selectedGroupUrl == null
                  ? 'Selecciona un grupo para continuar'
                  : 'Elige al menos una actividad para salir en vivo',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _activateBlitz() async {
    // Hard guard against rapid double-tap: set the flag BEFORE any awaited
    // check so a second tap that arrives during the premium lookup is a
    // no-op. The backend also enforces one active blitz per group, but
    // this prevents the confusing "I got an error after tapping twice" UX.
    if (_isActivating) return;
    if (!_canActivate) return;
    setState(() => _isActivating = true);

    // Premium gate: check max_blitz_per_week
    final features = ref.read(planFeaturesProvider);
    if (!features.canCreate('max_blitz_per_week', -1)) {
      // Need to count this week's blitzes
      try {
        final api = ref.read(apiClientProvider);
        final allBlitzes = await api.getBlitzes();
        final now = DateTime.now();
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        final weekStartDate = DateTime(weekStart.year, weekStart.month, weekStart.day);
        final thisWeekCount = allBlitzes
            .where((b) => b.createdAt != null && b.createdAt!.isAfter(weekStartDate))
            .length;
        if (!features.canCreate('max_blitz_per_week', thisWeekCount)) {
          if (mounted) {
            setState(() => _isActivating = false);
            UpgradePromptSheet.show(context, 'max_blitz_per_week');
          }
          return;
        }
      } catch (_) {
        // If we can't check, let the backend enforce it
      }
    }

    try {
      final blitz =
          await ref.read(blitzNotifierProvider.notifier).activateBlitz(
                groupUrl: _selectedGroupUrl!,
                durationMinutes: _durationMinutes,
                activityTypes: _selectedActivities.toList(),
                minOpponentSize: _minOpponentSize,
                maxOpponentSize: _maxOpponentSize,
                swipeMode: _swipeMode,
              );

      if (blitz == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.accentCoral,
              content: Text(
                'No se pudo iniciar el Blitz. Intenta de nuevo.',
                style: GoogleFonts.dmSans(color: AppColors.textWhite),
              ),
            ),
          );
        }
        return;
      }

      // Await the provider refresh so BlitzTabScreen has the new blitz
      // ready before we navigate, then switch tabs explicitly. Relying on
      // invalidate-then-rerender left users stranded on the start screen.
      ref.invalidate(activeBlitzProvider);
      await ref.read(activeBlitzProvider.future);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.accentGreen,
          content: Row(
            children: [
              const Icon(LucideIcons.zap, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                '¡Blitz iniciado!',
                style: GoogleFonts.dmSans(
                  color: AppColors.textWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      context.go('/blitz');
    } catch (e) {
      // Backend returns `existing_blitz_id` when the group already has an
      // active blitz. Treat that as "you're already in one" — refresh the
      // provider so BlitzTabScreen swaps in BlitzLiveScreen, and surface a
      // snackbar so the user understands what happened (we may already be
      // sitting on /blitz, so a route-level go() would be a no-op).
      final errStr = e.toString();
      if (errStr.contains('existing_blitz_id') ||
          errStr.contains('ya tiene un Blitz activo')) {
        try {
          ref.invalidate(activeBlitzProvider);
          await ref.read(activeBlitzProvider.future);
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.accentIndigo,
              content: Row(
                children: [
                  const Icon(LucideIcons.zap, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Tu grupo ya tiene un Blitz activo',
                      style: GoogleFonts.dmSans(
                        color: AppColors.textWhite,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }
      if (mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isActivating = false);
      }
    }
  }
}
