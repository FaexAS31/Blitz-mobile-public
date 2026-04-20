/// Type of message content.
enum MessageType { text, image, audio, system, location }

/// Status of a sent message.
enum MessageStatus { pending, sent, delivered, read }

/// Message model - represents a single message in a chat.
class MessageModel {
  final int? id;
  final String? url;
  final String? chat; // hyperlinked URL to Chat
  final String? sender; // hyperlinked URL to User
  final int? senderId; // numeric sender ID for WebSocket messages
  final String? senderName;
  final String? senderInitials;
  final String? senderAvatar;
  final MessageType messageType;
  final String content;
  final String? imageUrl;
  final String? thumbnailUrl;
  final String? _audioUrl;
  final Map<String, dynamic>? metadata;
  final bool isRead;
  final DateTime? readAt;
  final List<int> readByUserIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MessageModel({
    this.id,
    this.url,
    this.chat,
    this.sender,
    this.senderId,
    this.senderName,
    this.senderInitials,
    this.senderAvatar,
    this.messageType = MessageType.text,
    required this.content,
    this.imageUrl,
    this.thumbnailUrl,
    String? audioUrl,
    this.metadata,
    this.isRead = false,
    this.readAt,
    this.readByUserIds = const [],
    this.createdAt,
    this.updatedAt,
  }) : _audioUrl = audioUrl;

  /// Get the status of this message based on read state.
  MessageStatus get status {
    if (readByUserIds.isNotEmpty || isRead) {
      return MessageStatus.read;
    }
    return MessageStatus.sent;
  }

  /// Create a message from WebSocket event data.
  factory MessageModel.fromWebSocket(Map<String, dynamic> data) {
    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    return MessageModel(
      id: data['message_id'] as int?,
      senderId: data['sender_id'] as int?,
      senderName: data['sender_name'] as String?,
      senderAvatar: data['sender_avatar'] as String?,
      messageType: _parseMessageType(data['message_type'] as String?),
      content: data['content'] as String? ?? '',
      imageUrl: metadata['image_url'] as String?,
      thumbnailUrl: metadata['thumbnail_url'] as String?,
      metadata: metadata,
      createdAt: data['created_at'] != null
          ? DateTime.tryParse(data['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    final metadata = json['metadata'] as Map<String, dynamic>? ?? {};
    final readByList = (json['read_by_user_ids'] as List<dynamic>?)
        ?.map((e) => e as int)
        .toList() ?? [];
    return MessageModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      chat: json['chat'] as String?,
      sender: json['sender'] as String?,
      senderId: json['sender_id'] as int?,
      senderName: json['sender_name'] as String?,
      senderInitials: json['sender_initials'] as String?,
      senderAvatar: json['sender_avatar'] as String?,
      messageType: _parseMessageType(json['message_type'] as String?),
      content: json['text'] as String? ?? json['content'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? metadata['image_url'] as String?,
      thumbnailUrl: metadata['thumbnail_url'] as String?,
      audioUrl: json['audio_url'] as String? ?? metadata['audio_url'] as String?,
      metadata: metadata,
      isRead: json['is_read'] as bool? ?? false,
      readAt: json['read_at'] != null
          ? DateTime.tryParse(json['read_at'].toString())
          : null,
      readByUserIds: readByList,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (chat != null) 'chat': chat,
      if (sender != null) 'sender': sender,
      'message_type': messageType.name,
      'content': content,
      if (imageUrl != null) 'image_url': imageUrl,
    };
  }

  MessageModel copyWith({
    int? id,
    String? url,
    String? chat,
    String? sender,
    int? senderId,
    String? senderName,
    String? senderInitials,
    String? senderAvatar,
    MessageType? messageType,
    String? content,
    String? imageUrl,
    String? thumbnailUrl,
    String? audioUrl,
    Map<String, dynamic>? metadata,
    bool? isRead,
    DateTime? readAt,
    List<int>? readByUserIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MessageModel(
      id: id ?? this.id,
      url: url ?? this.url,
      chat: chat ?? this.chat,
      sender: sender ?? this.sender,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderInitials: senderInitials ?? this.senderInitials,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      messageType: messageType ?? this.messageType,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      audioUrl: audioUrl ?? _audioUrl,
      metadata: metadata ?? this.metadata,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      readByUserIds: readByUserIds ?? this.readByUserIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Format time for display in chat bubble.
  String get timeDisplay {
    if (createdAt == null) return '';
    final hour = createdAt!.hour;
    final minute = createdAt!.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  /// Check if this message is from the current user.
  bool isFromUser(String? currentUserUrl) {
    return sender == currentUserUrl;
  }

  /// Check if this is a system message.
  bool get isSystem => messageType == MessageType.system;

  static MessageType _parseMessageType(String? value) {
    switch (value) {
      case 'text':
        return MessageType.text;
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

  /// Audio URL. Prefers the top-level model field, falls back to metadata
  /// for messages emitted via WebSocket where metadata is the carrier.
  String? get audioUrl => _audioUrl ?? metadata?['audio_url'] as String?;

  /// Get audio duration in seconds from metadata.
  int? get audioDurationSeconds => metadata?['duration_seconds'] as int?;

  /// Check if this is an audio message.
  bool get isAudio => messageType == MessageType.audio;

  /// Check if message is from a specific user ID.
  bool isFromUserId(int? userId) {
    return senderId == userId;
  }
}
