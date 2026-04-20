import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/providers/premium_providers.dart';
import '../../../../core/services/photo_upload_service.dart';
import '../../../../core/services/websocket_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/report_sheet.dart';
import '../../providers/chat_providers.dart';
import '../../providers/presence_providers.dart';
import '../../providers/websocket_providers.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../widgets/solo_blitz_cta.dart';
import '../widgets/typing_indicator.dart';
import '../widgets/voice_record_button.dart';

/// Screen for viewing and sending messages in a chat.
class ChatConversationScreen extends ConsumerStatefulWidget {
  const ChatConversationScreen({
    super.key,
    required this.chatId,
    this.chatTitle,
    this.matchId,
    this.isSolo = false,
    this.soloMatchId,
  });

  final int chatId;
  final String? chatTitle;
  final int? matchId;
  final bool isSolo;
  final int? soloMatchId;

  @override
  ConsumerState<ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends ConsumerState<ChatConversationScreen> with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  final _photoService = PhotoUploadService();
  late String _chatUrl;

  // Local state
  final List<MessageModel> _localMessages = [];
  bool _isSending = false;
  bool _isUploading = false;
  bool _wsConnected = false;
  StreamSubscription<WebSocketEvent>? _wsSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Construct chat URL from ID
    _chatUrl = '${ApiConstants.baseUrl}/chats/${widget.chatId}/';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeChat();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wsSubscription?.cancel();
    _disconnectWebSocket();
    ref.read(messagePollingProvider.notifier).stopPolling();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconnectWebSocket();
    } else if (state == AppLifecycleState.paused) {
      _disconnectWebSocket();
    }
  }

  Widget _buildPartnerAvatar() {
    final chats = ref.watch(userChatsProvider).valueOrNull ?? const [];
    String? photo;
    for (final c in chats) {
      if (c.id == widget.chatId) {
        photo = c.partnerPhoto;
        break;
      }
    }
    final fallback = Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accentIndigo, AppColors.accentGreen],
        ),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        LucideIcons.heartHandshake,
        color: Colors.white,
        size: 16,
      ),
    );
    if (photo == null || photo.isEmpty) return fallback;
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: photo,
        width: 32,
        height: 32,
        fit: BoxFit.cover,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }

  Widget _buildSubtitle() {
    final colors = AppColors.of(context);

    if (!_wsConnected) {
      return Text(
        'Conectando...',
        style: GoogleFonts.dmSans(
          fontSize: 11,
          color: colors.textSecondary,
        ),
      );
    }

    final onlineAsync = ref.watch(onlineCountProvider(widget.chatId));
    return onlineAsync.when(
      data: (data) {
        if (data.totalParticipants == 0) return const SizedBox.shrink();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${data.totalParticipants} miembros',
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: colors.textSecondary,
              ),
            ),
            if (data.onlineCount > 0) ...[
              Text(
                ' \u00B7 ',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: colors.textSecondary,
                ),
              ),
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(right: 3),
                decoration: const BoxDecoration(
                  color: Color(0xFF4CAF50),
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                '${data.onlineCount} en línea',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: const Color(0xFF4CAF50),
                ),
              ),
            ],
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  void _onTitleTap() {
    if (widget.matchId == null) return;
    context.push('/matches/${widget.matchId}');
  }

  Future<void> _initializeChat() async {
    // Load existing messages
    await _loadMessages();

    // Connect to WebSocket for real-time updates
    await _connectWebSocket();

    // Mark messages as read
    _markAsRead();
  }

  Future<void> _loadMessages() async {
    try {
      // Force refresh to get latest messages
      ref.invalidate(chatMessagesProvider(_chatUrl));
    } catch (e) {
      debugPrint('Error loading messages: $e');
    }
  }

  Future<void> _connectWebSocket() async {
    final wsService = ref.read(chatWebSocketProvider(widget.chatId));

    // Listen for WebSocket events
    _wsSubscription = wsService.events.listen(_handleWebSocketEvent);

    // Connect
    final connected = await wsService.connect();
    if (mounted) {
      setState(() => _wsConnected = connected);
    }
  }

  void _disconnectWebSocket() {
    final wsService = ref.read(chatWebSocketProvider(widget.chatId));
    wsService.disconnect();
    if (mounted) {
      setState(() => _wsConnected = false);
    }
  }

  Future<void> _reconnectWebSocket() async {
    if (!_wsConnected) {
      await _connectWebSocket();

      // Refresh messages to catch anything sent during disconnection
      if (_wsConnected) {
        ref.invalidate(chatMessagesProvider(_chatUrl));
      }
    }
  }

  void _handleWebSocketEvent(WebSocketEvent event) {
    switch (event) {
      case NewMessageEvent e:
        _handleNewMessage(e);
        break;

      case TypingEvent e:
        _handleTyping(e);
        break;

      case ReadReceiptEvent e:
        _handleReadReceipt(e);
        break;

      case ConnectionStateEvent e:
        if (mounted) {
          setState(() => _wsConnected = e.isConnected);
        }
        // Toggle polling fallback based on WebSocket state
        if (e.isConnected) {
          ref.read(messagePollingProvider.notifier).stopPolling();
        } else {
          ref.read(messagePollingProvider.notifier).startPolling(_chatUrl);
          if (e.error != null) {
            debugPrint('WebSocket error: ${e.error}');
          }
        }
        break;

      case UserJoinedEvent _:
      case UserLeftEvent _:
        // Could show "User joined/left" indicator
        break;

      case ErrorEvent e:
        debugPrint('WebSocket error: ${e.message}');
        break;
    }
  }

  void _handleNewMessage(NewMessageEvent event) {
    final message = MessageModel(
      id: event.messageId,
      senderId: event.senderId,
      senderName: event.senderName,
      senderAvatar: event.senderAvatar,
      messageType: _parseMessageType(event.messageType),
      content: event.content,
      imageUrl: event.metadata['image_url'] as String?,
      thumbnailUrl: event.metadata['thumbnail_url'] as String?,
      metadata: event.metadata,
      createdAt: event.createdAt,
    );

    // Add to local messages if not already present
    if (!_localMessages.any((m) => m.id == message.id)) {
      setState(() {
        _localMessages.add(message);
      });
      _scrollToBottom();

      // Mark as read if from someone else
      final currentUser = ref.read(currentUserProvider).valueOrNull;
      if (currentUser != null && event.senderId != currentUser.id) {
        _markMessageAsRead(event.messageId);
      }
    }
  }

  void _handleTyping(TypingEvent event) {
    final typingNotifier = ref.read(chatTypingUsersProvider(widget.chatId).notifier);
    typingNotifier.setTyping(event.userId, event.userName, event.isTyping);
  }

  void _handleReadReceipt(ReadReceiptEvent event) {
    final receiptsNotifier = ref.read(chatReadReceiptsProvider(widget.chatId).notifier);
    receiptsNotifier.markAsReadBy(event.userId, event.messageIds);

    // Update local messages
    setState(() {
      for (int i = 0; i < _localMessages.length; i++) {
        final msg = _localMessages[i];
        if (msg.id != null && event.messageIds.contains(msg.id)) {
          _localMessages[i] = msg.copyWith(
            isRead: true,
            readByUserIds: [...msg.readByUserIds, event.userId],
          );
        }
      }
    });
  }

  void _markAsRead() {
    ref.read(chatNotifierProvider.notifier).markAsRead(_chatUrl);
  }

  void _markMessageAsRead(int messageId) {
    if (_wsConnected) {
      final wsService = ref.read(chatWebSocketProvider(widget.chatId));
      wsService.markAsRead([messageId]);
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _sendMessage(String content) async {
    if (_isSending || content.trim().isEmpty) return;

    setState(() => _isSending = true);

    // Always send via HTTP for reliability — WS connection state can be stale.
    // WS is used for receiving real-time updates; HTTP ensures persistence.
    final message = await ref.read(chatNotifierProvider.notifier).sendMessage(
      chatUrl: _chatUrl,
      content: content,
    );

    if (mounted) {
      setState(() => _isSending = false);
    }

    if (message != null) {
      // Add to local messages so it shows immediately (WS echo will dedup)
      if (!_localMessages.any((m) => m.id == message.id)) {
        setState(() {
          _localMessages.add(message);
        });
      }
      _scrollToBottom();
    } else {
      if (mounted) {
        showErrorSnackBar(context, 'No se pudo enviar el mensaje');
      }
    }
  }

  Future<void> _sendImage(File file) async {
    if (_isUploading) return;

    setState(() => _isUploading = true);

    try {
      // Upload image to Firebase Storage
      final result = await _photoService.uploadChatImage(file, widget.chatId);

      // Send message via HTTP for reliability
      final message = await ref.read(chatNotifierProvider.notifier).sendMessage(
        chatUrl: _chatUrl,
        content: '',
        messageType: 'image',
        metadata: {
          'image_url': result.imageUrl,
          'thumbnail_url': result.thumbnailUrl,
        },
      );

      if (message != null && !_localMessages.any((m) => m.id == message.id)) {
        setState(() {
          _localMessages.add(message);
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('[Chat] Image send failed: $e');
      if (mounted) {
        final msg = e.toString().contains('unauthorized') ||
                e.toString().contains('permission') ||
                e.toString().contains('403')
            ? 'Carga de imagen denegada — revisa las reglas de Firebase Storage'
            : 'No se pudo enviar la imagen';
        showErrorSnackBar(context, msg);
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _onTypingChanged(bool isTyping) {
    if (_wsConnected) {
      final wsService = ref.read(chatWebSocketProvider(widget.chatId));
      wsService.sendTyping(isTyping);
    }
  }

  MessageType _parseMessageType(String type) {
    switch (type) {
      case 'image':
        return MessageType.image;
      case 'audio':
        return MessageType.audio;
      case 'system':
        return MessageType.system;
      case 'location':
        return MessageType.location;
      default:
        return MessageType.text;
    }
  }

  Future<void> _sendAudio(VoiceRecordingResult recording) async {
    if (_isUploading) return;

    setState(() => _isUploading = true);

    try {
      // Upload audio to Firebase Storage
      final result = await _photoService.uploadChatAudio(
        File(recording.filePath),
        widget.chatId,
        durationSeconds: recording.durationSeconds,
      );

      // Send message via HTTP for reliability
      final message = await ref.read(chatNotifierProvider.notifier).sendMessage(
        chatUrl: _chatUrl,
        content: '',
        messageType: 'audio',
        metadata: {
          'audio_url': result.audioUrl,
          'duration_seconds': recording.durationSeconds,
        },
      );

      if (message != null && !_localMessages.any((m) => m.id == message.id)) {
        setState(() {
          _localMessages.add(message);
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, 'No se pudo enviar el mensaje de voz');
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }

      // Clean up temp file
      try {
        final tempFile = File(recording.filePath);
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {
        // Ignore cleanup errors
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final messagesAsync = ref.watch(chatMessagesProvider(_chatUrl));
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final typingUsers = ref.watch(chatTypingUsersProvider(widget.chatId));

    // Combine server messages with local WebSocket messages
    final List<MessageModel> allMessages = messagesAsync.when(
      data: (serverMessages) {
        final combined = <MessageModel>[...serverMessages];
        for (final localMsg in _localMessages) {
          if (!combined.any((m) => m.id == localMsg.id)) {
            combined.add(localMsg);
          }
        }
        combined.sort((a, b) {
          final aTime = a.createdAt ?? DateTime.now();
          final bTime = b.createdAt ?? DateTime.now();
          return aTime.compareTo(bTime);
        });
        return combined;
      },
      loading: () => _localMessages,
      error: (_, _) => _localMessages,
    );

    // Scroll to bottom when messages change
    ref.listen(chatMessagesProvider(_chatUrl), (_, next) {
      if (next.hasValue) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      backgroundColor: colors.bgPage,
      appBar: AppBar(
        backgroundColor: colors.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: GestureDetector(
          onTap: _onTitleTap,
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isSolo) ...[
                    _buildPartnerAvatar(),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.chatTitle ?? 'Chat',
                      style: GoogleFonts.bricolageGrotesque(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.matchId != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                  ],
                ],
              ),
              _buildSubtitle(),
            ],
          ),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: Icon(LucideIcons.moreVertical,
                color: colors.textSecondary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            color: colors.bgCard,
            onSelected: (value) {
              switch (value) {
                case 'refresh':
                  ref.invalidate(chatMessagesProvider(_chatUrl));
                  break;
                case 'report':
                  ReportSheet.show(
                    context,
                    ref: ref,
                    reportType: ReportType.message,
                    targetId: widget.chatId,
                  );
                  break;
              }
            },
            itemBuilder: (context) {
              final itemColors = AppColors.of(context);
              return [
                PopupMenuItem(
                  value: 'refresh',
                  child: Row(
                    children: [
                      Icon(LucideIcons.refreshCw, size: 16, color: itemColors.textSecondary),
                      const SizedBox(width: 8),
                      Text('Actualizar mensajes', style: GoogleFonts.dmSans(fontSize: 13)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      const Icon(LucideIcons.flag, size: 16, color: AppColors.accentCoral),
                      const SizedBox(width: 8),
                      Text('Reportar', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.accentCoral)),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.isSolo && widget.soloMatchId != null)
            SoloBlitzCta(
              chatId: widget.chatId,
              soloMatchId: widget.soloMatchId!,
            ),

          // Messages list
          Expanded(
            child: messagesAsync.when(
              loading: () {
                if (_localMessages.isEmpty) {
                  return const MessagesListSkeleton();
                }
                return _buildMessagesList(allMessages, currentUser);
              },
              error: (error, _) {
                if (_localMessages.isEmpty) {
                  return ErrorState(
                    message: 'No se pudieron cargar los mensajes',
                    onRetry: () => ref.invalidate(chatMessagesProvider(_chatUrl)),
                  );
                }
                return _buildMessagesList(allMessages, currentUser);
              },
              data: (_) => _buildMessagesList(allMessages, currentUser),
            ),
          ),

          // Typing indicator
          if (typingUsers.isNotEmpty)
            TypingIndicator(typingUsers: typingUsers),

          // Message input
          MessageInput(
            onSend: _sendMessage,
            onSendImage: _sendImage,
            onSendAudio: _sendAudio,
            onTypingChanged: _onTypingChanged,
            enabled: !_isSending,
            isUploading: _isUploading,
            voiceChatEnabled: ref.watch(planFeaturesProvider).hasFeature('voice_chat'),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshMessages() async {
    ref.invalidate(chatMessagesProvider(_chatUrl));
    try {
      await ref.read(chatMessagesProvider(_chatUrl).future);
    } catch (_) {
      // Swallow errors — the list already shows its own error state.
    }
  }

  Widget _buildMessagesList(List<MessageModel> messages, UserModel? currentUser) {
    if (messages.isEmpty) {
      return RefreshIndicator(
        color: AppColors.accentCoral,
        onRefresh: _refreshMessages,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: _buildEmptyState(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.accentCoral,
      onRefresh: _refreshMessages,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        itemCount: messages.length,
        itemBuilder: (context, index) {
        final message = messages[index];

        // Determine if from current user
        final isFromCurrentUser = message.sender == currentUser?.url ||
            message.senderId == currentUser?.id;

        // Check if we should show date separator
        Widget? dateSeparator;
        if (index == 0 ||
            _shouldShowDateSeparator(
              messages[index - 1].createdAt,
              message.createdAt,
            )) {
          dateSeparator = DateSeparator(
            date: message.createdAt ?? DateTime.now(),
          );
        }

        // Check if we should show sender name
        final showSender = index == 0 ||
            messages[index - 1].sender != message.sender ||
            messages[index - 1].senderId != message.senderId;

          return Column(
            children: [
              if (dateSeparator != null) dateSeparator,
              MessageBubble(
                message: message,
                isFromCurrentUser: isFromCurrentUser,
                showSender: showSender,
                currentUserId: currentUser?.id,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final colors = AppColors.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colors.badgeIndigo,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.messageCircle,
              color: AppColors.accentIndigo,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Sin mensajes aún',
            style: GoogleFonts.bricolageGrotesque(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Envía un mensaje para iniciar la conversación.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  bool _shouldShowDateSeparator(DateTime? prev, DateTime? current) {
    if (prev == null || current == null) return false;
    return prev.day != current.day ||
        prev.month != current.month ||
        prev.year != current.year;
  }
}
