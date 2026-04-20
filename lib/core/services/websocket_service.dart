import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../constants/api_constants.dart';

/// WebSocket events that can be received from the server
sealed class WebSocketEvent {}

class NewMessageEvent extends WebSocketEvent {
  final int messageId;
  final String content;
  final String messageType;
  final Map<String, dynamic> metadata;
  final int senderId;
  final String senderName;
  final String? senderAvatar;
  final DateTime createdAt;

  NewMessageEvent({
    required this.messageId,
    required this.content,
    required this.messageType,
    required this.metadata,
    required this.senderId,
    required this.senderName,
    this.senderAvatar,
    required this.createdAt,
  });
}

class TypingEvent extends WebSocketEvent {
  final int userId;
  final String userName;
  final bool isTyping;

  TypingEvent({
    required this.userId,
    required this.userName,
    required this.isTyping,
  });
}

class ReadReceiptEvent extends WebSocketEvent {
  final int userId;
  final List<int> messageIds;
  final DateTime readAt;

  ReadReceiptEvent({
    required this.userId,
    required this.messageIds,
    required this.readAt,
  });
}

class UserJoinedEvent extends WebSocketEvent {
  final int userId;
  final String userName;

  UserJoinedEvent({required this.userId, required this.userName});
}

class UserLeftEvent extends WebSocketEvent {
  final int userId;

  UserLeftEvent({required this.userId});
}

class ConnectionStateEvent extends WebSocketEvent {
  final bool isConnected;
  final String? error;

  ConnectionStateEvent({required this.isConnected, this.error});
}

class ErrorEvent extends WebSocketEvent {
  final String message;

  ErrorEvent({required this.message});
}

/// Service for managing WebSocket connection to a chat room
class ChatWebSocketService {
  final int chatId;

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _pingTimer;
  Timer? _pongTimer;
  Timer? _reconnectTimer;

  bool _isConnected = false;
  bool _isDisposed = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const int _maxBackoffMs = 30000;

  final _eventController = StreamController<WebSocketEvent>.broadcast();

  /// Stream of WebSocket events
  Stream<WebSocketEvent> get events => _eventController.stream;

  /// Safely emit an event — no-op if the controller has been closed
  /// (e.g. after dispose or while reconnecting post-disposal).
  void _emit(WebSocketEvent event) {
    if (_isDisposed || _eventController.isClosed) return;
    _eventController.add(event);
  }

  /// Whether the WebSocket is currently connected
  bool get isConnected => _isConnected;

  ChatWebSocketService({required this.chatId});

  /// Get the WebSocket URL derived from the API base URL.
  /// ApiConstants.baseUrl is resolved at startup (emulator vs physical).
  String get _wsBaseUrl {
    final uri = Uri.parse(ApiConstants.baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return '$scheme://${uri.host}:${uri.port}/ws';
  }

  /// Connect to the chat WebSocket
  Future<bool> connect() async {
    if (_isDisposed) {
      debugPrint('[WebSocket] Service is disposed, cannot connect');
      return false;
    }

    if (_isConnected) {
      debugPrint('[WebSocket] Already connected to chat $chatId');
      return true;
    }

    try {
      // Get Firebase token for authentication
      final user = fb.FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('[WebSocket] No Firebase user, cannot connect');
        _emit(ConnectionStateEvent(
          isConnected: false,
          error: 'Not authenticated',
        ));
        return false;
      }

      final token = await user.getIdToken();
      if (token == null) {
        debugPrint('[WebSocket] Could not get Firebase token');
        _emit(ConnectionStateEvent(
          isConnected: false,
          error: 'Could not get auth token',
        ));
        return false;
      }

      // Build WebSocket URL with token
      final wsUrl = Uri.parse('$_wsBaseUrl/chat/$chatId/?token=$token');
      debugPrint('[WebSocket] Connecting to: $wsUrl');

      _channel = WebSocketChannel.connect(wsUrl);

      // Listen for messages
      _subscription = _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDisconnect,
        cancelOnError: false,
      );

      _isConnected = true;
      _reconnectAttempts = 0;
      _startPingTimer();

      _emit(ConnectionStateEvent(isConnected: true));
      debugPrint('[WebSocket] Connected to chat $chatId');

      return true;
    } catch (e) {
      debugPrint('[WebSocket] Connection error: $e');
      _isConnected = false;
      _emit(ConnectionStateEvent(
        isConnected: false,
        error: e.toString(),
      ));
      _scheduleReconnect();
      return false;
    }
  }

  /// Disconnect from the WebSocket
  Future<void> disconnect() async {
    debugPrint('[WebSocket] Disconnecting from chat $chatId');

    _pingTimer?.cancel();
    _pingTimer = null;

    _pongTimer?.cancel();
    _pongTimer = null;

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    await _subscription?.cancel();
    _subscription = null;

    await _channel?.sink.close();
    _channel = null;

    _isConnected = false;
    _emit(ConnectionStateEvent(isConnected: false));
  }

  /// Dispose the service (call when done)
  void dispose() {
    _isDisposed = true;
    disconnect();
    if (!_eventController.isClosed) {
      _eventController.close();
    }
  }

  /// Send a chat message
  void sendMessage({
    required String content,
    String messageType = 'text',
    Map<String, dynamic>? metadata,
  }) {
    _send({
      'type': 'chat_message',
      'content': content,
      'message_type': messageType,
      'metadata': metadata ?? {},
    });
  }

  /// Send typing status
  void sendTyping(bool isTyping) {
    _send({
      'type': 'typing',
      'is_typing': isTyping,
    });
  }

  /// Mark messages as read
  void markAsRead(List<int> messageIds) {
    if (messageIds.isEmpty) return;

    _send({
      'type': 'message_read',
      'message_ids': messageIds,
    });
  }

  void _send(Map<String, dynamic> data) {
    if (!_isConnected || _channel == null) {
      debugPrint('[WebSocket] Cannot send - not connected');
      return;
    }

    try {
      _channel!.sink.add(jsonEncode(data));
    } catch (e) {
      debugPrint('[WebSocket] Send error: $e');
    }
  }

  void _handleMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String) as Map<String, dynamic>;
      final type = data['type'] as String?;

      switch (type) {
        case 'chat_message':
          _emit(NewMessageEvent(
            messageId: data['message_id'] as int,
            content: data['content'] as String? ?? '',
            messageType: data['message_type'] as String? ?? 'text',
            metadata: (data['metadata'] as Map<String, dynamic>?) ?? {},
            senderId: data['sender_id'] as int,
            senderName: data['sender_name'] as String? ?? 'Unknown',
            senderAvatar: data['sender_avatar'] as String?,
            createdAt: DateTime.tryParse(data['created_at']?.toString() ?? '') ?? DateTime.now(),
          ));
          break;

        case 'typing':
          _emit(TypingEvent(
            userId: data['user_id'] as int,
            userName: data['user_name'] as String? ?? 'Someone',
            isTyping: data['is_typing'] as bool? ?? false,
          ));
          break;

        case 'read_receipt':
          final messageIds = (data['message_ids'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ?? [];
          _emit(ReadReceiptEvent(
            userId: data['user_id'] as int,
            messageIds: messageIds,
            readAt: DateTime.tryParse(data['read_at']?.toString() ?? '') ?? DateTime.now(),
          ));
          break;

        case 'user_joined':
          _emit(UserJoinedEvent(
            userId: data['user_id'] as int,
            userName: data['user_name'] as String? ?? 'Someone',
          ));
          break;

        case 'user_left':
          _emit(UserLeftEvent(
            userId: data['user_id'] as int,
          ));
          break;

        case 'error':
          _emit(ErrorEvent(
            message: data['message'] as String? ?? 'Unknown error',
          ));
          break;

        case 'pong':
          _pongTimer?.cancel();
          break;

        default:
          debugPrint('[WebSocket] Unknown message type: $type');
      }
    } catch (e) {
      debugPrint('[WebSocket] Error parsing message: $e');
    }
  }

  void _handleError(dynamic error) {
    debugPrint('[WebSocket] Stream error: $error');
    _isConnected = false;
    _emit(ConnectionStateEvent(
      isConnected: false,
      error: error.toString(),
    ));
    _scheduleReconnect();
  }

  void _handleDisconnect() {
    debugPrint('[WebSocket] Connection closed');
    _isConnected = false;
    _pingTimer?.cancel();

    if (!_isDisposed) {
      _emit(ConnectionStateEvent(isConnected: false));
      _scheduleReconnect();
    }
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pongTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isConnected) {
        _send({'type': 'ping'});
        // Expect pong within 10 seconds
        _pongTimer?.cancel();
        _pongTimer = Timer(const Duration(seconds: 10), () {
          debugPrint('[WebSocket] Pong timeout — reconnecting');
          _reconnect();
        });
      }
    });
  }

  /// Force-disconnect and schedule a reconnect.
  void _reconnect() {
    _isConnected = false;
    _pingTimer?.cancel();
    _pongTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    _emit(ConnectionStateEvent(isConnected: false));
    _scheduleReconnect();
  }

  /// Exponential backoff reconnect: min(1000 * 2^attempts, 30000)ms.
  void _scheduleReconnect() {
    if (_isDisposed) return;

    _reconnectTimer?.cancel();

    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('[WebSocket] Max reconnect attempts reached');
      _emit(ErrorEvent(
        message: 'Unable to connect after $_maxReconnectAttempts attempts',
      ));
      return;
    }

    _reconnectAttempts++;
    final delayMs = math.min(1000 * (1 << _reconnectAttempts), _maxBackoffMs);
    debugPrint('[WebSocket] Scheduling reconnect attempt $_reconnectAttempts in ${delayMs}ms');

    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!_isDisposed && !_isConnected) {
        connect();
      }
    });
  }
}
