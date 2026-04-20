import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../friends/providers/friends_providers.dart';

/// Bottom sheet to invite accepted friends to a group.
class InviteFriendsSheet extends ConsumerStatefulWidget {
  const InviteFriendsSheet({
    super.key,
    required this.groupId,
    this.existingMemberIds = const {},
  });

  final int groupId;
  final Set<int> existingMemberIds;

  @override
  ConsumerState<InviteFriendsSheet> createState() => _InviteFriendsSheetState();
}

class _InviteFriendsSheetState extends ConsumerState<InviteFriendsSheet> {
  final _selectedIds = <int>{};
  bool _isSending = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final friendsAsync = ref.watch(enrichedFriendsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: colors.bgPage,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle + header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(LucideIcons.userPlus, size: 22, color: AppColors.accentCoral),
                      const SizedBox(width: 10),
                      Text(
                        'Invitar amigos',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (_selectedIds.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accentCoral.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_selectedIds.length}',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentCoral,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Friends list
            Expanded(
              child: friendsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.accentCoral),
                ),
                error: (_, _) => Center(
                  child: Text(
                    'No se pudieron cargar los amigos',
                    style: GoogleFonts.dmSans(color: colors.textSecondary),
                  ),
                ),
                data: (data) {
                  final friends = data.friends;
                  if (friends.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.userX, size: 40, color: colors.textPlaceholder),
                            const SizedBox(height: 12),
                            Text(
                              'No tienes amigos para invitar',
                              style: GoogleFonts.dmSans(
                                fontSize: 15,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: friends.length,
                    itemBuilder: (context, index) {
                      final friend = friends[index];
                      final userId = friend.user.id;
                      if (userId == null) return const SizedBox.shrink();

                      final isMember = widget.existingMemberIds.contains(userId);
                      final isSelected = _selectedIds.contains(userId);

                      return GestureDetector(
                        onTap: isMember
                            ? null
                            : () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedIds.remove(userId);
                                  } else {
                                    _selectedIds.add(userId);
                                  }
                                });
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              // Avatar with profile photo
                              _buildFriendAvatar(friend, isMember, colors),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      friend.name,
                                      style: GoogleFonts.dmSans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: isMember
                                            ? colors.textPlaceholder
                                            : colors.textPrimary,
                                      ),
                                    ),
                                    if (isMember)
                                      Text(
                                        'Ya es miembro',
                                        style: GoogleFonts.dmSans(
                                          fontSize: 12,
                                          color: colors.textPlaceholder,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              // Checkbox
                              if (isMember)
                                Icon(LucideIcons.check, size: 20, color: AppColors.accentGreen)
                              else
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
                                      ? const Icon(LucideIcons.check, size: 14, color: Colors.white)
                                      : null,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Invite button
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: GestureDetector(
                  onTap: _selectedIds.isNotEmpty && !_isSending ? _sendInvites : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: _selectedIds.isNotEmpty
                          ? const LinearGradient(
                              colors: [AppColors.gradientStart, AppColors.gradientEnd],
                            )
                          : null,
                      color: _selectedIds.isEmpty ? colors.bgCard : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: _isSending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _selectedIds.isEmpty
                                  ? 'Selecciona amigos'
                                  : 'Invitar (${_selectedIds.length})',
                              style: GoogleFonts.dmSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _selectedIds.isNotEmpty
                                    ? Colors.white
                                    : colors.textPlaceholder,
                              ),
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

  Widget _buildFriendAvatar(FriendDisplay friend, bool isMember, AppColorSet colors) {
    final photoUrl = friend.profilePhoto;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty && !isMember;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isMember
            ? colors.textPlaceholder.withValues(alpha: 0.2)
            : friend.avatarColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? CachedNetworkImage(
              imageUrl: photoUrl,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              placeholder: (_, __) => _buildInitials(friend, isMember, colors),
              errorWidget: (_, __, ___) => _buildInitials(friend, isMember, colors),
            )
          : _buildInitials(friend, isMember, colors),
    );
  }

  Widget _buildInitials(FriendDisplay friend, bool isMember, AppColorSet colors) {
    return Center(
      child: Text(
        friend.initials,
        style: GoogleFonts.dmSans(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: isMember ? colors.textPlaceholder : Colors.white,
        ),
      ),
    );
  }

  Future<void> _sendInvites() async {
    setState(() => _isSending = true);

    try {
      final api = ref.read(apiClientProvider);
      await api.inviteMembers(widget.groupId, _selectedIds.toList());

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_selectedIds.length} invitación(es) enviada(s)')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ErrorHandler.showError(context, mapError(e));
      }
    }
  }
}
