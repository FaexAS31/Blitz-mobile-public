enum NotificationType {
  blitzMatch,
  blitzLike,
  blitzVoteRequest,
  newMessage,
  friendRequest,
  groupInvite,
  meetupProposed,
  meetupConfirmed,
  blitzExpiring,
  soloConnection,
  soloMatch,
  system,
}

class NotificationModel {
  final int? id;
  final String? url;
  final String? user; // hyperlinked URL
  final NotificationType notificationType;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  const NotificationModel({
    this.id,
    this.url,
    this.user,
    required this.notificationType,
    required this.title,
    required this.body,
    this.data,
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      user: json['user'] as String?,
      notificationType: _parseType(json['notification_type'] as String?),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      data: json['data'] as Map<String, dynamic>?,
      isRead: json['is_read'] as bool? ?? false,
      readAt: json['read_at'] != null
          ? DateTime.tryParse(json['read_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (user != null) 'user': user,
      'notification_type': _typeToString(notificationType),
      'title': title,
      'body': body,
      if (data != null) 'data': data,
      'is_read': isRead,
    };
  }

  static NotificationType _parseType(String? type) {
    switch (type?.toLowerCase()) {
      case 'blitz_match':
        return NotificationType.blitzMatch;
      case 'blitz_like':
        return NotificationType.blitzLike;
      case 'blitz_vote_request':
        return NotificationType.blitzVoteRequest;
      case 'new_message':
        return NotificationType.newMessage;
      case 'friend_request':
        return NotificationType.friendRequest;
      case 'group_invite':
        return NotificationType.groupInvite;
      case 'meetup_proposed':
        return NotificationType.meetupProposed;
      case 'meetup_confirmed':
        return NotificationType.meetupConfirmed;
      case 'blitz_expiring':
        return NotificationType.blitzExpiring;
      case 'solo_connection':
        return NotificationType.soloConnection;
      case 'solo_match':
        return NotificationType.soloMatch;
      default:
        return NotificationType.system;
    }
  }

  static String _typeToString(NotificationType type) {
    switch (type) {
      case NotificationType.blitzMatch:
        return 'blitz_match';
      case NotificationType.blitzLike:
        return 'blitz_like';
      case NotificationType.blitzVoteRequest:
        return 'blitz_vote_request';
      case NotificationType.newMessage:
        return 'new_message';
      case NotificationType.friendRequest:
        return 'friend_request';
      case NotificationType.groupInvite:
        return 'group_invite';
      case NotificationType.meetupProposed:
        return 'meetup_proposed';
      case NotificationType.meetupConfirmed:
        return 'meetup_confirmed';
      case NotificationType.blitzExpiring:
        return 'blitz_expiring';
      case NotificationType.soloConnection:
        return 'solo_connection';
      case NotificationType.soloMatch:
        return 'solo_match';
      case NotificationType.system:
        return 'system';
    }
  }
}
