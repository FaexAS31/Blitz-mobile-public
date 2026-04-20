import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../friends/providers/friends_providers.dart';
import '../../providers/groups_providers.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _nameController = TextEditingController();
  final _selectedFriends = <FriendDisplay>{};
  bool _loading = false;
  bool _showMembers = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    // Premium gate: check max_groups limit
    final features = ref.read(planFeaturesProvider);
    final groups = ref.read(userGroupsProvider).valueOrNull ?? [];
    if (!features.canCreate('max_groups', groups.length)) {
      if (mounted) UpgradePromptSheet.show(context, 'max_groups');
      return;
    }

    final name = _nameController.text.trim();
    final nameError = Validators.groupName(name);
    if (nameError != null) {
      ErrorHandler.showError(
        context,
        ValidationException(message: nameError),
      );
      return;
    }

    if (_selectedFriends.isEmpty) {
      ErrorHandler.showError(
        context,
        const ValidationException(message: 'Agrega al menos 1 amigo para crear un grupo'),
      );
      // Expand the members section to help user
      setState(() => _showMembers = true);
      return;
    }

    setState(() => _loading = true);

    try {
      final notifier = ref.read(groupsNotifierProvider.notifier);
      final group = await notifier.createGroup(
        name: name,
        selectedMembers: _selectedFriends.toList(),
      );

      if (!mounted) return;
      setState(() => _loading = false);

      showSuccessSnackBar(context, '"$name" creado!');

      // Navigate to the new group's detail page
      if (group.id != null) {
        context.go('/groups/${group.id}');
      } else {
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);

      final appError = mapError(e);
      // Show upgrade prompt for limit_reached (403)
      if (appError is ForbiddenException ||
          (e.toString().contains('limit_reached'))) {
        UpgradePromptSheet.show(context, 'max_groups');
        return;
      }
      if (appError is ValidationException) {
        ErrorHandler.showValidationErrors(context, appError);
      } else {
        ErrorHandler.showError(
          context,
          appError,
          onRetry: appError.isRecoverable ? _createGroup : null,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fbUser = ref.watch(authStateProvider).valueOrNull;
    final displayName = fbUser?.displayName ?? 'Tú';
    final friendsAsync = ref.watch(enrichedFriendsProvider);
    final hasFriends = friendsAsync.maybeWhen(
      data: (data) => data.friends.isNotEmpty,
      orElse: () => false,
    );

    return Scaffold(
      backgroundColor: colors.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 56,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        child: Icon(LucideIcons.x,
                            color: colors.textPrimary, size: 20),
                      ),
                    ),
                    Text(
                      'Crear Grupo',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
            ),

            // Content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Group name input
                  AppTextField(
                    label: 'Nombre del grupo',
                    hint: 'Equipo del finde',
                    controller: _nameController,
                  ),

                  const SizedBox(height: 16),

                  // Leader note
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.badgeYellow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.crown,
                            color: Color(0xFFD97706), size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Serás el Líder de este grupo',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFD97706),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Add members section (expandable, optional)
                  if (hasFriends) ...[
                    GestureDetector(
                      onTap: () => setState(() => _showMembers = !_showMembers),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _selectedFriends.isNotEmpty
                                    ? AppColors.accentGreen
                                    : colors.textPlaceholder.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                LucideIcons.userPlus,
                                size: 20,
                                color: _selectedFriends.isNotEmpty
                                    ? Colors.white
                                    : colors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        _selectedFriends.isEmpty
                                            ? 'Agregar miembros'
                                            : '${_selectedFriends.length} miembro${_selectedFriends.length > 1 ? 's' : ''} agregado${_selectedFriends.length > 1 ? 's' : ''}',
                                        style: GoogleFonts.dmSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      if (_selectedFriends.isEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.accentCoral,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'Obligatorio',
                                            style: GoogleFonts.dmSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Los grupos necesitan al menos 2 personas',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 12,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              _showMembers
                                  ? LucideIcons.chevronUp
                                  : LucideIcons.chevronDown,
                              size: 20,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Expanded members list
                    if (_showMembers) ...[
                      const SizedBox(height: 12),
                      _buildMembersList(displayName),
                    ],
                  ] else ...[
                    // No friends - show add friends prompt
                    GestureDetector(
                      onTap: () => context.push('/friends/add'),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.badgeCoral,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.accentCoral.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.accentCoral,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                LucideIcons.userPlus,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Agrega amigos primero',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Los grupos necesitan al menos 2 personas',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 12,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              LucideIcons.chevronRight,
                              size: 20,
                              color: AppColors.accentCoral,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Create button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.accentCoral))
                  : GradientButton(
                      text: 'Crear Grupo',
                      icon: LucideIcons.sparkles,
                      onPressed: _createGroup,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersList(String displayName) {
    final colors = AppColors.of(context);
    final friendsAsync = ref.watch(enrichedFriendsProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // You (leader) - always shown
          _MemberChip(
            name: displayName,
            initials: displayName
                .split(' ')
                .where((w) => w.isNotEmpty)
                .take(2)
                .map((w) => w[0].toUpperCase())
                .join(),
            color: AppColors.accentCoral,
            isLeader: true,
          ),

          const SizedBox(height: 12),

          // Friends list
          friendsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.accentCoral,
                  strokeWidth: 2,
                ),
              ),
            ),
            error: (_, _) => Text(
              'No se pudieron cargar los amigos',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
            data: (data) {
              if (data.friends.isEmpty) {
                return const SizedBox.shrink();
              }

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: data.friends.map((friend) {
                  final isSelected = _selectedFriends.contains(friend);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedFriends.remove(friend);
                        } else {
                          _selectedFriends.add(friend);
                        }
                      });
                    },
                    child: _MemberChip(
                      name: friend.name,
                      initials: friend.initials,
                      color: friend.avatarColor,
                      isSelected: isSelected,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MemberChip extends StatelessWidget {
  const _MemberChip({
    required this.name,
    required this.initials,
    required this.color,
    this.isLeader = false,
    this.isSelected = false,
  });

  final String name;
  final String initials;
  final Color color;
  final bool isLeader;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isLeader
            ? colors.badgeCoral
            : isSelected
                ? AppColors.accentGreen.withValues(alpha: 0.15)
                : colors.bgPage,
        borderRadius: BorderRadius.circular(20),
        border: isSelected && !isLeader
            ? Border.all(color: AppColors.accentGreen)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials.isNotEmpty ? initials[0] : '?',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isLeader
                  ? AppColors.accentCoral
                  : isSelected
                      ? AppColors.accentGreen
                      : colors.textPrimary,
            ),
          ),
          if (isLeader) ...[
            const SizedBox(width: 6),
            const Icon(
              LucideIcons.crown,
              size: 12,
              color: AppColors.accentCoral,
            ),
          ] else if (isSelected) ...[
            const SizedBox(width: 6),
            const Icon(
              LucideIcons.check,
              size: 14,
              color: AppColors.accentGreen,
            ),
          ],
        ],
      ),
    );
  }
}
