import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../friends/providers/friends_providers.dart';

IconData _iconForType(NotificationType type) {
  switch (type) {
    case NotificationType.blitzMatch:
      return LucideIcons.zap;
    case NotificationType.blitzLike:
      return LucideIcons.heart;
    case NotificationType.blitzVoteRequest:
      return LucideIcons.vote;
    case NotificationType.newMessage:
      return LucideIcons.messageCircle;
    case NotificationType.friendRequest:
      return LucideIcons.userPlus;
    case NotificationType.groupInvite:
      return LucideIcons.users;
    case NotificationType.meetupProposed:
      return LucideIcons.mapPin;
    case NotificationType.meetupConfirmed:
      return LucideIcons.checkCircle;
    case NotificationType.blitzExpiring:
      return LucideIcons.clock;
    case NotificationType.soloConnection:
      return LucideIcons.heartHandshake;
    case NotificationType.soloMatch:
      return LucideIcons.sparkles;
    case NotificationType.system:
      return LucideIcons.bell;
  }
}

Color _colorForType(NotificationType type, AppColorSet colors) {
  switch (type) {
    case NotificationType.blitzMatch:
    case NotificationType.blitzLike:
    case NotificationType.blitzExpiring:
      return AppColors.accentCoral;
    case NotificationType.friendRequest:
    case NotificationType.groupInvite:
      return AppColors.accentIndigo;
    case NotificationType.meetupProposed:
    case NotificationType.meetupConfirmed:
      return AppColors.accentGreen;
    case NotificationType.newMessage:
      return AppColors.accentIndigo;
    case NotificationType.blitzVoteRequest:
      return const Color(0xFFD97706);
    case NotificationType.soloConnection:
      return AppColors.accentCoral;
    case NotificationType.soloMatch:
      return AppColors.accentGreen;
    case NotificationType.system:
      return colors.textSecondary;
  }
}

Color _bgColorForType(NotificationType type, AppColorSet colors) {
  switch (type) {
    case NotificationType.blitzMatch:
    case NotificationType.blitzLike:
    case NotificationType.blitzExpiring:
    case NotificationType.soloConnection:
      return colors.badgeCoral;
    case NotificationType.friendRequest:
    case NotificationType.groupInvite:
    case NotificationType.newMessage:
      return colors.badgeIndigo;
    case NotificationType.meetupProposed:
    case NotificationType.meetupConfirmed:
    case NotificationType.soloMatch:
      return colors.badgeGreen;
    case NotificationType.blitzVoteRequest:
      return colors.badgeYellow;
    case NotificationType.system:
      return colors.bgCard;
  }
}

/// Extracts an integer ID from a hyperlinked API URL like
/// "http://localhost:8000/api/chats/5/" → 5
int? _extractIdFromUrl(String? url) {
  if (url == null) return null;
  try {
    final segments =
        Uri.parse(url).pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;
    return int.tryParse(segments.last);
  } catch (_) {
    return null;
  }
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final Timer _refreshTimer;

  @override
  void initState() {
    super.initState();
    // Force fresh fetch on screen open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(notificationsProvider);
    });
    // Auto-refresh every 30 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) ref.invalidate(notificationsProvider);
    });
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    super.dispose();
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(apiClientProvider).markAllNotificationsRead();
      ref.invalidate(notificationsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Todas las notificaciones marcadas como leídas',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentGreen,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al marcar notificaciones',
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
    final notificationsAsync = ref.watch(notificationsProvider);
    final isPremium = ref.watch(isPremiumProvider);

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
                      'Notificaciones',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _markAllRead,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.checkCheck,
                                size: 16, color: colors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              'Marcar todas',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.textSecondary,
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

            // Content
            Expanded(
              child: notificationsAsync.when(
                loading: () => const NotificationsListSkeleton(count: 6),
                error: (error, _) {
                  final appError = mapError(error);
                  return ErrorState(
                    message: ErrorMessages.notificationsLoadFailed,
                    details: appError.message,
                    icon: LucideIcons.bell,
                    onRetry: appError.isRecoverable
                        ? () => ref.invalidate(notificationsProvider)
                        : null,
                  );
                },
                data: (notifications) {
                  if (notifications.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: colors.bgCard,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(LucideIcons.bellOff,
                                size: 32, color: colors.border),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sin notificaciones aún',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Aquí verás tus actualizaciones',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.accentCoral,
                    onRefresh: () async {
                      ref.invalidate(notificationsProvider);
                      await ref.read(notificationsProvider.future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(24),
                      itemCount: notifications.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final n = notifications[i];
                        return _NotificationCard(
                          notification: n,
                          isPremium: isPremium,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends ConsumerStatefulWidget {
  const _NotificationCard({
    required this.notification,
    required this.isPremium,
  });

  final NotificationModel notification;
  final bool isPremium;

  @override
  ConsumerState<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends ConsumerState<_NotificationCard> {
  bool _isActioning = false;
  bool _isHandled = false;

  /// Premium-gated notification types:
  /// - blitzLike: who liked your group (premium insight)
  /// - soloMatch: solo match details (premium insight)
  static const _premiumGatedTypes = {
    NotificationType.blitzLike,
    NotificationType.soloMatch,
  };

  bool get _isPremiumGated =>
      !widget.isPremium &&
      _premiumGatedTypes.contains(widget.notification.notificationType);

  /// Types that show inline Accept/Decline buttons.
  bool get _hasInlineActions =>
      !_isHandled &&
      (widget.notification.notificationType == NotificationType.friendRequest ||
          widget.notification.notificationType == NotificationType.groupInvite);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final n = widget.notification;
    final color = _colorForType(n.notificationType, colors);
    final bgColor = _bgColorForType(n.notificationType, colors);
    final icon = _iconForType(n.notificationType);

    final card = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: n.isRead ? colors.bgCard : colors.bgPage,
        borderRadius: BorderRadius.circular(16),
        border: n.isRead ? null : Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight:
                            n.isRead ? FontWeight.w500 : FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      n.body,
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (n.createdAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _timeAgo(n.createdAt!),
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          color: colors.textPlaceholder,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!n.isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(
                    color: AppColors.accentCoral,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),

          // Inline action buttons for friend_request and group_invite
          if (_hasInlineActions) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _isActioning ? null : () => _handleDecline(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.border),
                      ),
                      child: Center(
                        child: Text(
                          'Rechazar',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: _isActioning ? null : () => _handleAccept(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.accentGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: _isActioning
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Aceptar',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Handled feedback
          if (_isHandled) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Acción completada',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.accentGreen,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (_isPremiumGated) {
      return GestureDetector(
        onTap: () => context.push('/premium'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: card,
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.bgPage.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.lock,
                              size: 16, color: AppColors.accentIndigo),
                          const SizedBox(width: 8),
                          Text(
                            'Premium',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentIndigo,
                            ),
                          ),
                        ],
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

    return GestureDetector(
      onTap: () => _handleTap(),
      child: card,
    );
  }

  /// Handle tap — mark as read + navigate based on type.
  Future<void> _handleTap() async {
    final n = widget.notification;

    // Mark as read
    if (!n.isRead && n.url != null) {
      try {
        final api = ref.read(apiClientProvider);
        await api.markNotificationRead(n.url!);
        ref.invalidate(notificationsProvider);
      } catch (_) {}
    }

    if (!mounted) return;

    // Navigate based on notification type
    switch (n.notificationType) {
      case NotificationType.newMessage:
        final chatId = _extractIdFromData('chat_id') ??
            _extractIdFromData('chat');
        if (chatId != null) {
          context.push('/chat/$chatId');
        } else {
          context.push('/chats');
        }
        break;

      case NotificationType.blitzMatch:
        final matchId = _extractIdFromData('match_id') ??
            _extractIdFromData('match');
        if (matchId != null) {
          context.push('/matches/$matchId');
        } else {
          context.go('/matches');
        }
        break;

      case NotificationType.meetupProposed:
      case NotificationType.meetupConfirmed:
        final matchId = _extractIdFromData('match_id') ??
            _extractIdFromData('match');
        if (matchId != null) {
          context.push('/matches/$matchId');
        }
        break;

      case NotificationType.blitzVoteRequest:
        final interactionId = _extractIdFromData('interaction_id');
        if (interactionId != null) {
          context.push('/blitz/consensus/$interactionId');
        } else {
          context.go('/blitz');
        }
        break;

      case NotificationType.blitzExpiring:
        context.go('/blitz');
        break;

      case NotificationType.friendRequest:
        context.push('/friends');
        break;

      case NotificationType.groupInvite:
        final groupId = _extractIdFromData('group_id') ??
            _extractIdFromData('group');
        if (groupId != null) {
          context.push('/groups/$groupId');
        } else {
          context.push('/groups');
        }
        break;

      case NotificationType.soloConnection:
        context.push('/solo/connections');
        break;

      case NotificationType.soloMatch:
        final matchId = _extractIdFromData('match_id') ??
            _extractIdFromData('solo_match_id');
        if (matchId != null) {
          context.push('/solo/coordination/$matchId');
        } else {
          context.push('/solo/connections');
        }
        break;

      case NotificationType.blitzLike:
      case NotificationType.system:
        // No specific navigation
        break;
    }
  }

  /// Extract an integer ID from the notification `data` map.
  int? _extractIdFromData(String key) {
    final data = widget.notification.data;
    if (data == null) return null;
    final value = data[key];
    if (value is int) return value;
    if (value is String) {
      // Try direct parse
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
      // Try extracting from URL
      return _extractIdFromUrl(value);
    }
    return null;
  }

  /// Handle accept action for friend_request or group_invite.
  Future<void> _handleAccept() async {
    setState(() => _isActioning = true);
    final n = widget.notification;

    try {
      if (n.notificationType == NotificationType.friendRequest) {
        // Find matching pending friendship and accept it
        final friendshipUrl = _extractUrlFromData('friendship');
        if (friendshipUrl != null) {
          await ref
              .read(apiClientProvider)
              .updateFriendship(friendshipUrl, status: 'accepted');
        } else {
          // Fallback: try via FriendsNotifier which refreshes friendships list
          // and look for the friendship from notification user
          final friendships = await ref.read(friendshipsProvider.future);
          final currentUser = await ref.read(currentUserProvider.future);
          final matching = friendships.where((f) =>
              f.status == FriendshipStatus.pending &&
              f.userTo == currentUser?.url);
          if (matching.isNotEmpty) {
            final fs = matching.first;
            if (fs.url != null) {
              await ref
                  .read(apiClientProvider)
                  .updateFriendship(fs.url!, status: 'accepted');
            }
          }
        }
        ref.invalidate(friendshipsProvider);
        ref.invalidate(enrichedFriendsProvider);
      } else if (n.notificationType == NotificationType.groupInvite) {
        // Group invite accept via dedicated endpoint
        final invitationId = _extractIdFromData('invitation_id');
        if (invitationId != null) {
          await ref.read(apiClientProvider).acceptGroupInvitation(invitationId);
        } else {
          // Fallback: join via invite code
          final code = n.data?['invite_code'] as String?;
          if (code != null) {
            await ref.read(apiClientProvider).joinGroupByInviteCode(code);
          }
        }
        ref.invalidate(userGroupsProvider);
      }

      ref.invalidate(notificationsProvider);
      if (mounted) {
        setState(() {
          _isActioning = false;
          _isHandled = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActioning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al procesar la acción',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    }
  }

  /// Handle decline action for friend_request or group_invite.
  Future<void> _handleDecline() async {
    setState(() => _isActioning = true);
    final n = widget.notification;

    try {
      if (n.notificationType == NotificationType.friendRequest) {
        final friendshipUrl = _extractUrlFromData('friendship');
        if (friendshipUrl != null) {
          await ref
              .read(apiClientProvider)
              .updateFriendship(friendshipUrl, status: 'rejected');
        } else {
          final friendships = await ref.read(friendshipsProvider.future);
          final currentUser = await ref.read(currentUserProvider.future);
          final matching = friendships.where((f) =>
              f.status == FriendshipStatus.pending &&
              f.userTo == currentUser?.url);
          if (matching.isNotEmpty) {
            final fs = matching.first;
            if (fs.url != null) {
              await ref
                  .read(apiClientProvider)
                  .updateFriendship(fs.url!, status: 'rejected');
            }
          }
        }
        ref.invalidate(friendshipsProvider);
        ref.invalidate(enrichedFriendsProvider);
      } else if (n.notificationType == NotificationType.groupInvite) {
        final invitationId = _extractIdFromData('invitation_id');
        if (invitationId != null) {
          await ref.read(apiClientProvider).declineGroupInvitation(invitationId);
        }
        ref.invalidate(userGroupsProvider);
      }

      ref.invalidate(notificationsProvider);
      if (mounted) {
        setState(() {
          _isActioning = false;
          _isHandled = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isActioning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al procesar la acción',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    }
  }

  /// Extract a URL string from notification data.
  String? _extractUrlFromData(String key) {
    final data = widget.notification.data;
    if (data == null) return null;
    final value = data[key];
    return value is String ? value : null;
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'hace ${diff.inHours}h';
    if (diff.inDays < 7) return 'hace ${diff.inDays}d';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
