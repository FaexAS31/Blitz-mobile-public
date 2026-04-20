import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';

class JoinByCodeScreen extends ConsumerStatefulWidget {
  const JoinByCodeScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  ConsumerState<JoinByCodeScreen> createState() => _JoinByCodeScreenState();
}

class _JoinByCodeScreenState extends ConsumerState<JoinByCodeScreen> {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();

  bool _isLoading = false;
  bool _isJoining = false;
  Map<String, dynamic>? _preview;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null) {
      _codeController.text = widget.initialCode!;
      _previewGroup();
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _cleanCode => _codeController.text.trim().toUpperCase();

  Future<void> _previewGroup() async {
    if (_cleanCode.isEmpty) {
      setState(() {
        _preview = null;
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final preview = await api.previewGroupByInviteCode(_cleanCode);
      if (mounted) {
        setState(() {
          _preview = {
            'groupId': preview.groupId,
            'groupName': preview.groupName,
            'memberCount': preview.memberCount,
            'description': preview.description,
            'isMember': preview.isMember,
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _preview = null;
          _error = 'Código de invitación inválido';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _joinGroup() async {
    if (_cleanCode.isEmpty || _isJoining) return;

    setState(() => _isJoining = true);

    try {
      final api = ref.read(apiClientProvider);
      final result = await api.joinGroupByInviteCode(_cleanCode);

      ref.invalidate(userGroupsProvider);

      if (mounted) {
        if (result.alreadyMember) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '¡Ya eres parte de este grupo!',
                style: GoogleFonts.dmSans(color: Colors.white),
              ),
              backgroundColor: AppColors.accentIndigo,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '¡Te uniste a ${result.group?.name ?? 'grupo'}!',
                style: GoogleFonts.dmSans(color: Colors.white),
              ),
              backgroundColor: AppColors.accentGreen,
            ),
          );
        }

        // Navigate to the group detail
        final groupId = result.group?.id;
        if (groupId != null) {
          context.go('/groups/$groupId');
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isJoining = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo unir al grupo. Verifica el código e intenta de nuevo.',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    }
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
                      'Unirse al grupo',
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

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ingresa el código de invitación',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Code input
                    Container(
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _error != null
                              ? AppColors.accentCoral
                              : colors.border,
                        ),
                      ),
                      child: TextField(
                        controller: _codeController,
                        focusNode: _focusNode,
                        textCapitalization: TextCapitalization.characters,
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                          letterSpacing: 3,
                        ),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          hintText: 'XXXXXXXX',
                          hintStyle: GoogleFonts.bricolageGrotesque(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: colors.textPlaceholder,
                            letterSpacing: 3,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        onChanged: (_) {
                          setState(() => _error = null);
                        },
                        onSubmitted: (_) => _previewGroup(),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: AppColors.accentCoral,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Look up button
                    GestureDetector(
                      onTap: _isLoading ? null : _previewGroup,
                      child: Container(
                        width: double.infinity,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isLoading)
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.textSecondary,
                                ),
                              )
                            else
                              Icon(LucideIcons.search,
                                  size: 18, color: colors.textSecondary),
                            const SizedBox(width: 8),
                            Text(
                              'Buscar grupo',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Preview card
                    if (_preview != null) ...[
                      Text(
                        'Grupo encontrado',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.accentGreen.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.gradientStart,
                                        AppColors.gradientEnd,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(LucideIcons.users,
                                      color: AppColors.textWhite, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _preview!['groupName'] ?? 'Group',
                                        style: GoogleFonts.bricolageGrotesque(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${_preview!['memberCount']} miembros',
                                        style: GoogleFonts.dmSans(
                                          fontSize: 13,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_preview!['isMember'] == true)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.accentGreen.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Miembro',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.accentGreen,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (_preview!['description'] != null &&
                                _preview!['description'].toString().isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                _preview!['description'],
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: colors.textSecondary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),

                    // Join button
                    if (_preview != null && _preview!['isMember'] != true)
                      GestureDetector(
                        onTap: _isJoining ? null : _joinGroup,
                        child: Container(
                          width: double.infinity,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.gradientStart,
                                AppColors.gradientEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isJoining)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.textWhite,
                                  ),
                                )
                              else ...[
                                const Icon(LucideIcons.userPlus,
                                    color: AppColors.textWhite, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Unirse al grupo',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textWhite,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    else if (_preview != null && _preview!['isMember'] == true)
                      GestureDetector(
                        onTap: () => context.go('/groups/${_preview!['groupId']}'),
                        child: Container(
                          width: double.infinity,
                          height: 52,
                          decoration: BoxDecoration(
                            color: colors.bgCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.arrowRight,
                                  color: colors.textPrimary, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Ver grupo',
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
