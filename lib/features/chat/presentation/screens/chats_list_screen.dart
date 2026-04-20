import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../providers/chat_providers.dart';

/// Screen showing list of all user's chats, split into Grupo and Solo tabs.
class ChatsListScreen extends ConsumerStatefulWidget {
  const ChatsListScreen({super.key});

  @override
  ConsumerState<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends ConsumerState<ChatsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final chatsAsync = ref.watch(sortedChatsProvider);

    return Scaffold(
      backgroundColor: colors.bgPage,
      appBar: AppBar(
        backgroundColor: colors.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Mensajes',
          style: GoogleFonts.bricolageGrotesque(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        centerTitle: false,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.accentCoral,
          unselectedLabelColor: colors.textSecondary,
          indicatorColor: AppColors.accentCoral,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.users, size: 16),
                  const SizedBox(width: 6),
                  chatsAsync.when(
                    data: (chats) {
                      final count = chats.where((c) => !c.isSolo).length;
                      return Text('Grupo${count > 0 ? ' ($count)' : ''}');
                    },
                    loading: () => const Text('Grupo'),
                    error: (_, _) => const Text('Grupo'),
                  ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.heartHandshake, size: 16),
                  const SizedBox(width: 6),
                  chatsAsync.when(
                    data: (chats) {
                      final count = chats.where((c) => c.isSolo).length;
                      return Text('Solo${count > 0 ? ' ($count)' : ''}');
                    },
                    loading: () => const Text('Solo'),
                    error: (_, _) => const Text('Solo'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.accentCoral,
        onRefresh: () async {
          ref.invalidate(userChatsProvider);
          await ref.read(userChatsProvider.future);
        },
        child: chatsAsync.when(
          loading: () => const ChatsListSkeleton(count: 6),
          error: (error, _) => ErrorState(
            message: 'No se pudieron cargar los chats',
            onRetry: () => ref.invalidate(userChatsProvider),
            onBack: () => context.pop(),
          ),
          data: (chats) {
            final groupChats = chats.where((c) => !c.isSolo).toList();
            final soloChats = chats.where((c) => c.isSolo).toList();

            return TabBarView(
              controller: _tabController,
              children: [
                _buildChatList(groupChats, colors, isGroup: true),
                _buildChatList(soloChats, colors, isGroup: false),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildChatList(
    List<ChatModel> chats,
    AppColorSet colors, {
    required bool isGroup,
  }) {
    if (chats.isEmpty) {
      return _buildEmptyState(colors, isGroup: isGroup);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: chats.length,
      itemBuilder: (context, index) {
        final chat = chats[index];
        return _ChatListItem(chat: chat);
      },
    );
  }

  Widget _buildEmptyState(AppColorSet colors, {required bool isGroup}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: colors.badgeCoral,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isGroup ? LucideIcons.messagesSquare : LucideIcons.heartHandshake,
              color: AppColors.accentCoral,
              size: 44,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            isGroup
                ? 'Sin chats de grupo aún'
                : 'Sin conexiones solo aún',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              isGroup
                  ? 'Cuando hagas match con otros grupos, tus conversaciones aparecerán aquí.'
                  : 'Cuando conectes con alguien en Solo Mode, tus chats aparecerán aquí.',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({required this.chat});

  final ChatModel chat;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        chat.isSolo && chat.partnerPhoto != null && chat.partnerPhoto!.isNotEmpty;
    final fallbackIcon = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: chat.isSolo
              ? [AppColors.accentIndigo, AppColors.accentGreen]
              : [AppColors.gradientStart, AppColors.gradientEnd],
        ),
        shape: BoxShape.circle,
      ),
      child: Icon(
        chat.isSolo ? LucideIcons.heartHandshake : LucideIcons.users,
        color: Colors.white,
        size: 24,
      ),
    );

    if (!hasPhoto) return fallbackIcon;

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: chat.partnerPhoto!,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        placeholder: (_, _) => fallbackIcon,
        errorWidget: (_, _, _) => fallbackIcon,
      ),
    );
  }
}

class _ChatListItem extends StatelessWidget {
  const _ChatListItem({required this.chat});

  final ChatModel chat;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hasUnread = chat.unreadCount > 0;

    return InkWell(
      onTap: () {
        if (chat.id != null) {
          final params = <String, String>{
            'title': chat.displayName,
            if (chat.matchId != null) 'matchId': '${chat.matchId}',
            if (chat.isSolo) 'isSolo': 'true',
            if (chat.soloMatchId != null) 'soloMatchId': '${chat.soloMatchId}',
          };
          final query = params.entries
              .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
              .join('&');
          context.push('/chat/${chat.id}?$query');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            // Avatar — solo chats prefer partner's profile photo
            _ChatAvatar(chat: chat),
            const SizedBox(width: 14),

            // Chat info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.displayName,
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        chat.lastMessageTimeDisplay,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: hasUnread
                              ? AppColors.accentCoral
                              : colors.textPlaceholder,
                          fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.lastMessagePreview ?? 'Sin mensajes aún',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            color: hasUnread
                                ? colors.textPrimary
                                : colors.textSecondary,
                            fontWeight: hasUnread ? FontWeight.w500 : FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentCoral,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            chat.unreadCount > 99 ? '99+' : '${chat.unreadCount}',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
