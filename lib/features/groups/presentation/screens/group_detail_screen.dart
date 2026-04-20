import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../shared/models/models.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/constants/interest_emojis.dart';
import '../../../../shared/widgets/member_avatar_stack.dart';
import '../../providers/groups_providers.dart';
import '../widgets/invite_friends_sheet.dart';

const _memberAvatarColors = [
  AppColors.accentCoral,
  AppColors.accentGreen,
  AppColors.accentIndigo,
  AppColors.accentYellow,
];

Color _getInterestAccent(String interest) {
  final lower = interest.toLowerCase();
  if (['fitness', 'sports', 'hiking', 'outdoors', 'dancing'].contains(lower)) {
    return AppColors.accentCoral;
  }
  if (['music', 'art', 'photography', 'cooking'].contains(lower)) {
    return AppColors.accentYellow;
  }
  if (['gaming', 'movies', 'tech', 'reading'].contains(lower)) {
    return AppColors.accentIndigo;
  }
  return AppColors.accentGreen;
}

class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final int groupId;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  bool _isDeleting = false;
  bool _isLeaving = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final groupAsync = ref.watch(groupDetailProvider(widget.groupId));
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      body: SafeArea(
        child: groupAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: _GroupDetailSkeleton(),
          ),
          error: (error, _) {
            final appError = mapError(error);
            return ErrorState(
              message: ErrorMessages.groupLoadFailed,
              details: appError.message,
              icon: LucideIcons.users,
              onRetry: appError.isRecoverable
                  ? () => ref.invalidate(groupDetailProvider(widget.groupId))
                  : null,
              onBack: () => context.pop(),
            );
          },
          data: (group) {
            if (group == null) {
              return ErrorState(
                message: 'Grupo no encontrado',
                icon: LucideIcons.users,
                onBack: () => context.pop(),
              );
            }

            final isLeader = currentUser.when(
              data: (u) =>
                  group.leader != null &&
                  u?.url != null &&
                  group.leader!['url'] == u!.url,
              loading: () => false,
              error: (_, _) => false,
            );

            return Column(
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
                            child: Icon(LucideIcons.arrowLeft,
                                color: colors.textPrimary, size: 20),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              group.name,
                              style: GoogleFonts.bricolageGrotesque(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _showSettingsMenu(context, group, isLeader),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.bgCard,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(LucideIcons.settings,
                                color: colors.textSecondary, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Hero avatars (matches group_card hero)
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Center(
                    child: group.url != null
                        ? GroupMemberAvatars(
                            groupUrl: group.url!,
                            size: 36,
                            overlap: 18,
                            maxDisplay: 4,
                            memberCount: group.memberCount,
                            borderColor: colors.bgPage,
                            heroTag: 'group-${widget.groupId}',
                          )
                        : const SizedBox(width: 36, height: 36),
                  ),
                ),

                // Content
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.accentCoral,
                    onRefresh: () async {
                      ref.invalidate(groupDetailProvider(widget.groupId));
                      if (group.url != null) {
                        ref.invalidate(groupMembersProvider(group.url!));
                      }
                      await ref.read(groupDetailProvider(widget.groupId).future);
                    },
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                      // Leader banner
                      if (isLeader)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.badgeYellow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Eres el Líder del Blitz',
                                style: GoogleFonts.dmSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFD97706),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Solo tú puedes activar Blitz para este grupo',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: const Color(0xFFD97706),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (isLeader) const SizedBox(height: 24),

                      // Members section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Miembros',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          Row(
                            children: [
                              if (isLeader)
                                GestureDetector(
                                  onTap: () => _showInviteFriendsSheet(context, group),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppColors.accentCoral.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(LucideIcons.userPlus, size: 14, color: AppColors.accentCoral),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Invitar',
                                          style: GoogleFonts.dmSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.accentCoral,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (isLeader) const SizedBox(width: 8),
                              Text(
                                '${group.memberCount} personas',
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Members list
                      group.url != null
                          ? _MembersList(
                              groupUrl: group.url!,
                              groupId: widget.groupId,
                              isLeader: isLeader,
                            )
                          : const SizedBox.shrink(),

                      const SizedBox(height: 24),

                      // Combined interests
                      if (group.combinedInterests.isNotEmpty) ...[
                        Row(
                          children: [
                            Text(
                              'Intereses del grupo',
                              style: GoogleFonts.dmSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.accentCoral
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${group.combinedInterests.length}',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentCoral,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: group.combinedInterests.map((name) {
                            final emoji = getInterestEmoji(name);
                            final accent = _getInterestAccent(name);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 14),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(emoji,
                                      style: const TextStyle(fontSize: 16)),
                                  const SizedBox(width: 6),
                                  Text(
                                    name,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Group stats
                      Text(
                        'Estadísticas del grupo',
                        style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              value: '${group.totalMatches}',
                              label: 'Matches',
                              valueColor: AppColors.accentCoral,
                              bgGradient: [
                                colors.badgeCoral,
                                colors.bgCard,
                              ],
                              borderColor: AppColors.accentCoral
                                  .withValues(alpha: 0.12),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatCard(
                              value: '${group.totalOutings}',
                              label: 'Salidas',
                              valueColor: AppColors.accentIndigo,
                              bgGradient: [
                                colors.badgeIndigo,
                                colors.bgCard,
                              ],
                              borderColor: AppColors.accentIndigo
                                  .withValues(alpha: 0.12),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatCard(
                              value: '${group.totalMemories}',
                              label: 'Recuerdos',
                              valueColor: AppColors.accentGreen,
                              bgGradient: [
                                colors.badgeGreen,
                                colors.bgCard,
                              ],
                              borderColor: AppColors.accentGreen
                                  .withValues(alpha: 0.12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ),

              ],
            );
          },
        ),
      ),
    );
  }

  void _showSettingsMenu(BuildContext context, group, bool isLeader) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final sheetColors = AppColors.of(ctx);
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: sheetColors.bgPage,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: sheetColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Edit group (leader only)
              if (isLeader)
                ListTile(
                  leading: Icon(LucideIcons.pencil, color: sheetColors.textSecondary),
                  title: Text(
                    'Editar grupo',
                    style: GoogleFonts.dmSans(fontSize: 15),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/groups/${widget.groupId}/edit');
                  },
                ),

              // Invite members
              ListTile(
                leading: Icon(LucideIcons.userPlus, color: sheetColors.textSecondary),
                title: Text(
                  'Compartir enlace de invitación',
                  style: GoogleFonts.dmSans(fontSize: 15),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showInviteSheet(context, group);
                },
              ),

              // Leave group (non-leaders)
              if (!isLeader)
                ListTile(
                  leading: const Icon(LucideIcons.logOut, color: AppColors.accentCoral),
                  title: Text(
                    'Salir del grupo',
                    style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.accentCoral),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmLeaveGroup(group);
                  },
                ),

              // Delete group (leader only)
              if (isLeader)
                ListTile(
                  leading: const Icon(LucideIcons.trash2, color: AppColors.accentCoral),
                  title: Text(
                    'Eliminar grupo',
                    style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.accentCoral),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDeleteGroup(group);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _confirmLeaveGroup(group) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Salir del grupo?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '¿Seguro que quieres salir de "${group.name}"?',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancelar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _leaveGroup(group);
            },
            child: Text(
              'Salir',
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

  void _confirmDeleteGroup(group) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Eliminar grupo?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Esto eliminará permanentemente "${group.name}" y removerá a todos los miembros. Esta acción no se puede deshacer.',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancelar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _deleteGroup(group);
            },
            child: Text(
              'Eliminar',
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

  Future<void> _leaveGroup(group) async {
    if (_isLeaving || group.url == null) return;

    setState(() => _isLeaving = true);

    try {
      final api = ref.read(apiClientProvider);
      final currentUser = await ref.read(currentUserProvider.future);

      if (currentUser?.url == null) return;

      // Find and delete the user's membership
      final memberships = await api.getGroupMemberships(
        groupUrl: group.url,
        userUrl: currentUser!.url,
      );

      if (memberships.isNotEmpty && memberships.first.url != null) {
        await api.deleteGroupMembership(memberships.first.url!);
      }

      ref.invalidate(userGroupsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saliste del grupo',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentGreen,
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e), onRetry: () => _leaveGroup(group));
      }
    } finally {
      if (mounted) setState(() => _isLeaving = false);
    }
  }

  Future<void> _deleteGroup(group) async {
    if (_isDeleting || group.url == null) return;

    setState(() => _isDeleting = true);

    try {
      final api = ref.read(apiClientProvider);
      await api.deleteGroup(group.url!);

      ref.invalidate(userGroupsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Grupo eliminado',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentGreen,
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e), onRetry: () => _deleteGroup(group));
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _showInviteFriendsSheet(BuildContext context, group) {
    // Collect existing member IDs from the already-fetched members provider
    final existingIds = <int>{};
    if (group.url != null) {
      final membersAsync = ref.read(groupMembersProvider(group.url!));
      membersAsync.whenData((members) {
        for (final m in members) {
          if (m.user.id != null) existingIds.add(m.user.id!);
        }
      });
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => InviteFriendsSheet(
        groupId: group.id,
        existingMemberIds: existingIds,
      ),
    );
  }

  void _showInviteSheet(BuildContext context, group) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _InviteCodeSheet(
        groupId: group.id,
        groupName: group.name,
      ),
    );
  }
}

class _InviteCodeSheet extends ConsumerStatefulWidget {
  const _InviteCodeSheet({
    required this.groupId,
    required this.groupName,
  });

  final int groupId;
  final String groupName;

  @override
  ConsumerState<_InviteCodeSheet> createState() => _InviteCodeSheetState();
}

class _InviteCodeSheetState extends ConsumerState<_InviteCodeSheet> {
  bool _isLoading = true;
  bool _isRegenerating = false;
  String? _inviteCode;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInviteCode();
  }

  Future<void> _loadInviteCode() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final info = await api.getGroupInviteCode(widget.groupId);
      if (mounted) {
        setState(() {
          _inviteCode = info.inviteCode;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'No se pudo cargar el código';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _regenerateCode() async {
    setState(() => _isRegenerating = true);

    try {
      final api = ref.read(apiClientProvider);
      final info = await api.regenerateGroupInviteCode(widget.groupId);
      if (mounted) {
        setState(() {
          _inviteCode = info.inviteCode;
          _isRegenerating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '¡Código de invitación regenerado!',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRegenerating = false);
        ErrorHandler.showError(context, mapError(e));
      }
    }
  }

  void _copyCode() {
    if (_inviteCode == null) return;
    Clipboard.setData(ClipboardData(text: _inviteCode!));
    HapticFeedback.mediumImpact();
    // Floating behavior + large bottom margin lifts the snackbar above the
    // invite bottom sheet; the default fixed behavior renders it behind
    // the sheet and the user never sees the confirmation.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
        content: Text(
          '¡Código copiado!',
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
        backgroundColor: AppColors.accentGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyLink() {
    if (_inviteCode == null) return;
    final link = 'https://squadup.app/join/$_inviteCode';
    Clipboard.setData(ClipboardData(text: link));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
        content: Text(
          '¡Enlace copiado!',
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
        backgroundColor: AppColors.accentGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareInvite() {
    if (_inviteCode == null) return;
    final shareText =
        '¡Únete a mi grupo "${widget.groupName}" en SquadUp! \n\nUsa el código: $_inviteCode\n\nO toca: https://squadup.app/join/$_inviteCode';
    SharePlus.instance.share(
      ShareParams(
        text: shareText,
        subject: 'Únete a ${widget.groupName} en SquadUp',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.bgPage,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: colors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Title
          Text(
            'Invitar a ${widget.groupName}',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Comparte este código o enlace con amigos',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Invite code display
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: CircularProgressIndicator(color: AppColors.accentCoral),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  const Icon(LucideIcons.alertCircle,
                      color: AppColors.accentCoral, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: GoogleFonts.dmSans(color: colors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _loadInviteCode,
                    child: Text(
                      'Reintentar',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentCoral,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            // Code box
            GestureDetector(
              onTap: _copyCode,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _inviteCode ?? '',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(LucideIcons.copy,
                        size: 20, color: colors.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toca para copiar',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: colors.textPlaceholder,
              ),
            ),
            const SizedBox(height: 24),

            // Action buttons row
            Row(
              children: [
                // Copy link button
                Expanded(
                  child: GestureDetector(
                    onTap: _copyLink,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.link,
                              size: 18, color: colors.textSecondary),
                          const SizedBox(width: 8),
                          Text(
                            'Copiar enlace',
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
                ),
                const SizedBox(width: 12),
                // Share button
                Expanded(
                  child: GestureDetector(
                    onTap: _shareInvite,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.gradientStart,
                            AppColors.gradientEnd
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.share2,
                              size: 18, color: AppColors.textWhite),
                          const SizedBox(width: 8),
                          Text(
                            'Compartir',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Regenerate code (small link)
            GestureDetector(
              onTap: _isRegenerating ? null : _regenerateCode,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isRegenerating)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.textSecondary,
                      ),
                    )
                  else
                    Icon(LucideIcons.refreshCw,
                        size: 14, color: colors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Generar nuevo código',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Bottom padding for safe area
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}

class _MembersList extends ConsumerStatefulWidget {
  const _MembersList({
    required this.groupUrl,
    required this.groupId,
    required this.isLeader,
  });

  final String groupUrl;
  final int groupId;
  final bool isLeader;

  @override
  ConsumerState<_MembersList> createState() => _MembersListState();
}

class _MembersListState extends ConsumerState<_MembersList> {
  int? _removingUserId;

  Future<void> _confirmRemoveMember(
    ({UserModel user, GroupMembershipModel membership}) member,
  ) async {
    final colors = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Remover miembro?',
          style: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '¿Seguro que quieres remover a ${member.user.fullName} del grupo?',
          style: GoogleFonts.dmSans(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancelar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Remover',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (member.membership.url == null) return;

    setState(() => _removingUserId = member.user.id);
    try {
      await ref
          .read(groupsNotifierProvider.notifier)
          .removeMember(member.membership.url!);
      ref.invalidate(groupMembersProvider(widget.groupUrl));
      ref.invalidate(groupDetailProvider(widget.groupId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${member.user.firstName} fue removido del grupo',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, mapError(e));
      }
    } finally {
      if (mounted) setState(() => _removingUserId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final membersAsync = ref.watch(groupMembersProvider(widget.groupUrl));

    return membersAsync.when(
      loading: () => const _MembersListSkeleton(),
      error: (error, _) {
        final appError = mapError(error);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              const Icon(LucideIcons.alertTriangle,
                  size: 16, color: AppColors.accentCoral),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appError.message,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    ref.invalidate(groupMembersProvider(widget.groupUrl)),
                child: Text(
                  'Reintentar',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentCoral,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      data: (members) {
        if (members.isEmpty) {
          return Text(
            'Sin miembros aún',
            style: GoogleFonts.dmSans(color: colors.textSecondary),
          );
        }
        return Column(
          children: members.asMap().entries.map((entry) {
            final i = entry.key;
            final m = entry.value;
            final isAdmin = m.membership.isAdmin;
            final isRemoving = _removingUserId == m.user.id;
            final avatarColor =
                _memberAvatarColors[i % _memberAvatarColors.length];

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    // Avatar with profile photo
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: avatarColor,
                        shape: BoxShape.circle,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: m.user.profilePhoto != null &&
                              m.user.profilePhoto!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: m.user.profilePhoto!,
                              fit: BoxFit.cover,
                              width: 44,
                              height: 44,
                              placeholder: (_, _) => Center(
                                child: Text(
                                  m.user.initials,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textWhite,
                                  ),
                                ),
                              ),
                              errorWidget: (_, _, _) => Center(
                                child: Text(
                                  m.user.initials,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textWhite,
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                m.user.initials,
                                style: GoogleFonts.dmSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textWhite,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.user.fullName,
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          if (isAdmin)
                            Row(
                              children: [
                                const Icon(LucideIcons.crown,
                                    size: 12, color: Color(0xFFD97706)),
                                const SizedBox(width: 4),
                                Text(
                                  'Líder',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFFD97706),
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              'Miembro',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Remove button (leader only, non-admin members)
                    if (widget.isLeader && !isAdmin)
                      isRemoving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accentCoral,
                              ),
                            )
                          : GestureDetector(
                              onTap: () => _confirmRemoveMember(m),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  LucideIcons.userMinus,
                                  size: 18,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.bgGradient,
    required this.borderColor,
  });

  final String value;
  final String label;
  final Color valueColor;
  final List<Color> bgGradient;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: bgGradient,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}


/// Skeleton loading state for group detail screen.
class _GroupDetailSkeleton extends StatelessWidget {
  const _GroupDetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header skeleton
        Row(
          children: const [
            ShimmerBox(width: 40, height: 40, borderRadius: 12),
            SizedBox(width: 16),
            Expanded(
              child: ShimmerBox(height: 24, borderRadius: 8),
            ),
            SizedBox(width: 16),
            ShimmerBox(width: 40, height: 40, borderRadius: 12),
          ],
        ),
        const SizedBox(height: 24),

        // Members section
        const ShimmerBox(width: 80, height: 18, borderRadius: 6),
        const SizedBox(height: 12),
        const _MembersListSkeleton(),

        const SizedBox(height: 24),

        // Interests section
        const ShimmerBox(width: 140, height: 18, borderRadius: 6),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            5,
            (_) => const ShimmerBox(width: 90, height: 36, borderRadius: 18),
          ),
        ),

        const SizedBox(height: 24),

        // Stats section
        const ShimmerBox(width: 100, height: 18, borderRadius: 6),
        const SizedBox(height: 14),
        Row(
          children: const [
            Expanded(child: ShimmerBox(height: 90, borderRadius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 90, borderRadius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 90, borderRadius: 18)),
          ],
        ),
      ],
    );
  }
}

/// Skeleton for the members list.
class _MembersListSkeleton extends StatelessWidget {
  const _MembersListSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      children: List.generate(
        3,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: const [
                ShimmerCircle(size: 44),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 120, height: 16, borderRadius: 6),
                      SizedBox(height: 6),
                      ShimmerBox(width: 60, height: 12, borderRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
