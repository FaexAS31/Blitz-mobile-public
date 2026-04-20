import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/models.dart';
import 'voice_message_bubble.dart';

/// A chat message bubble widget.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isFromCurrentUser,
    this.showSender = true,
    this.onImageTap,
    this.currentUserId,
  });

  final MessageModel message;
  final bool isFromCurrentUser;
  final bool showSender;
  final VoidCallback? onImageTap;
  final int? currentUserId;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    // System messages are centered
    if (message.isSystem) {
      return _buildSystemMessage(colors);
    }

    // Reserve avatar slot even when grouped, so consecutive bubbles
    // do not slide horizontally when the avatar is hidden.
    const avatarSlotWidth = 28.0 + 8.0; // avatar + gap

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment:
            isFromCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isFromCurrentUser)
            SizedBox(
              width: avatarSlotWidth,
              child: showSender
                  ? Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _buildAvatar(),
                    )
                  : null,
            ),
          Flexible(
            child: Column(
              crossAxisAlignment: isFromCurrentUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isFromCurrentUser && showSender && message.senderName != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 4),
                    child: Text(
                      message.senderName!,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                _buildMessageContent(context, colors),
              ],
            ),
          ),
          if (isFromCurrentUser)
            SizedBox(
              width: avatarSlotWidth,
              child: showSender
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _buildAvatar(),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context, AppColorSet colors) {
    // Image message
    if (message.messageType == MessageType.image) {
      return _buildImageMessage(context, colors);
    }

    // Audio message
    if (message.messageType == MessageType.audio) {
      return _buildAudioMessage(context, colors);
    }

    // Text message
    return _buildTextMessage(context, colors);
  }

  Widget _buildAudioMessage(BuildContext context, AppColorSet colors) {
    final audioUrl = message.audioUrl;
    final durationSeconds = message.audioDurationSeconds ?? 0;

    if (audioUrl == null || audioUrl.isEmpty) {
      // Fallback to text if no audio URL
      return _buildTextMessage(context, colors);
    }

    return VoiceMessageBubble(
      audioUrl: audioUrl,
      durationSeconds: durationSeconds,
      isFromCurrentUser: isFromCurrentUser,
      timeDisplay: message.timeDisplay,
      isRead: message.status == MessageStatus.read,
    );
  }

  Widget _buildTextMessage(BuildContext context, AppColorSet colors) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.7,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isFromCurrentUser
            ? AppColors.accentCoral
            : colors.bgCard,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isFromCurrentUser ? 18 : 4),
          bottomRight: Radius.circular(isFromCurrentUser ? 4 : 18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            message.content,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              color: isFromCurrentUser
                  ? Colors.white
                  : colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.timeDisplay,
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  color: isFromCurrentUser
                      ? Colors.white.withAlpha(180)
                      : colors.textPlaceholder,
                ),
              ),
              if (isFromCurrentUser) ...[
                const SizedBox(width: 4),
                _buildReadReceipt(),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageMessage(BuildContext context, AppColorSet colors) {
    final imageUrl = message.imageUrl ?? message.metadata?['image_url'] as String?;
    final thumbnailUrl = message.thumbnailUrl ?? message.metadata?['thumbnail_url'] as String?;
    final displayUrl = thumbnailUrl ?? imageUrl;

    if (displayUrl == null) {
      return _buildTextMessage(context, colors);
    }

    return GestureDetector(
      onTap: onImageTap ?? () => _showFullScreenImage(context, imageUrl!),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.65,
        ),
        decoration: BoxDecoration(
          color: isFromCurrentUser
              ? AppColors.accentCoral
              : colors.bgCard,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isFromCurrentUser ? 18 : 4),
            bottomRight: Radius.circular(isFromCurrentUser ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(
                  message.content.isEmpty && isFromCurrentUser ? 18 : 0,
                ),
                bottomRight: Radius.circular(
                  message.content.isEmpty && !isFromCurrentUser ? 18 : 0,
                ),
              ),
              child: CachedNetworkImage(
                imageUrl: displayUrl,
                width: 200,
                height: 200,
                fit: BoxFit.cover,
                placeholder: (_, _) => _buildImagePlaceholder(colors),
                errorWidget: (_, _, _) => _buildImageError(colors),
              ),
            ),
            if (message.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  message.content,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    color: isFromCurrentUser
                        ? Colors.white
                        : colors.textPrimary,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 12, bottom: 8, left: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.timeDisplay,
                    style: GoogleFonts.dmSans(
                      fontSize: 10,
                      color: isFromCurrentUser
                          ? Colors.white.withAlpha(180)
                          : colors.textPlaceholder,
                    ),
                  ),
                  if (isFromCurrentUser) ...[
                    const SizedBox(width: 4),
                    _buildReadReceipt(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder(AppColorSet colors) {
    return Container(
      width: 200,
      height: 200,
      color: colors.bgCard,
      child: const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.accentCoral,
        ),
      ),
    );
  }

  Widget _buildImageError(AppColorSet colors) {
    return Container(
      width: 200,
      height: 200,
      color: colors.bgCard,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            LucideIcons.imageOff,
            size: 32,
            color: colors.textSecondary,
          ),
          const SizedBox(height: 8),
          Text(
            'Failed to load',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadReceipt() {
    final isRead = message.status == MessageStatus.read;

    return Icon(
      isRead ? LucideIcons.checkCheck : LucideIcons.check,
      size: 14,
      color: isRead
          ? AppColors.accentIndigo
          : Colors.white.withAlpha(180),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullScreenImage(imageUrl: imageUrl),
      ),
    );
  }

  Widget _buildAvatar() {
    // If we have an avatar URL, show the image
    if (message.senderAvatar != null && message.senderAvatar!.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: message.senderAvatar!,
          width: 28,
          height: 28,
          fit: BoxFit.cover,
          placeholder: (_, _) => _buildInitialsAvatar(),
          errorWidget: (_, _, _) => _buildInitialsAvatar(),
        ),
      );
    }

    return _buildInitialsAvatar();
  }

  Widget _buildInitialsAvatar() {
    final initials = message.senderInitials ?? '?';
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: isFromCurrentUser
            ? const LinearGradient(
                colors: [AppColors.gradientStart, AppColors.gradientEnd],
              )
            : null,
        color: isFromCurrentUser ? null : AppColors.accentIndigo,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildSystemMessage(AppColorSet colors) {
    final text = _resolveSystemText();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            text,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  String _resolveSystemText() {
    final meta = message.metadata;
    if (meta == null) return message.content;
    final event = meta['event'] as String?;

    if (event == 'blitz_proposed') {
      final proposerId = (meta['proposer_id'] as num?)?.toInt();
      final activity = meta['activity_type'] as String? ?? '';
      final duration = (meta['duration_minutes'] as num?)?.toInt() ?? 0;
      final isMine = currentUserId != null && proposerId == currentUserId;
      if (isMine) {
        return 'Propusiste un Blitz de $activity ($duration min). Esperando confirmación de tu conexión.';
      }
    }
    return message.content;
  }
}

/// Full screen image viewer.
class _FullScreenImage extends StatelessWidget {
  final String imageUrl;

  const _FullScreenImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.x, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (_, _) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            errorWidget: (_, _, _) => const Icon(
              LucideIcons.imageOff,
              size: 64,
              color: Colors.white54,
            ),
          ),
        ),
      ),
    );
  }
}

/// Date separator for chat messages.
class DateSeparator extends StatelessWidget {
  const DateSeparator({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _formatDate(date),
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) return 'Today';
    if (messageDate == yesterday) return 'Yesterday';

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
