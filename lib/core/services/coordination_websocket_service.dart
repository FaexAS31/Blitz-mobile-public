import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../constants/api_constants.dart';

/// WebSocket events for coordination room
sealed class CoordinationWsEvent {}

class CoordinationUpdateEvent extends CoordinationWsEvent {
  final Map<String, dynamic> data;
  CoordinationUpdateEvent({required this.data});
}

class PartnerReadyEvent extends CoordinationWsEvent {
  final int userId;
  PartnerReadyEvent({required this.userId});
}

class BlitzStartedEvent extends CoordinationWsEvent {
  final Map<String, dynamic> blitzData;
  BlitzStartedEvent({required this.blitzData});
}

class CoordinationConnectionEvent extends CoordinationWsEvent {
  final bool isConnected;
  final String? error;
  CoordinationConnectionEvent({required this.isConnected, this.error});
}

class CoordinationErrorEvent extends CoordinationWsEvent {
  final String message;
  CoordinationErrorEvent({required this.message});
}

/// Service for managing WebSocket connection to a coordination room.
/// Mirrors ChatWebSocketService structure with exponential backoff.
class CoordinationWebSocketService {
  final int matchId;

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  bool _isConnected = false;
  bool _isDisposed = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const int _maxBackoffMs = 30000;

  final _eventController = StreamController<CoordinationWsEvent>.broadcast();

  /// Stream of coordination WebSocket events.
  Stream<CoordinationWsEvent> get events => _eventController.stream;

  /// Whether the WebSocket is currently connected.
  bool get isConnected => _isConnected;

  CoordinationWebSocketService({required this.matchId});

  String get _wsBaseUrl {
    final uri = Uri.parse(ApiConstants.baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return '$scheme://${uri.host}:${uri.port}/ws';
  }

  /// Connect to the coordination WebSocket.
  Future<bool> connect() async {
    if (_isDisposed) {
      debugPrint('[CoordWS] Service is disposed, cannot connect');
      return false;
    }

    try {
      final user = fb.FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('[CoordWS] No Firebase user, cannot connect');
        return false;
      }

      final token = await user.getIdToken();
      final url = '$_wsBaseUrl/coordination/$matchId/?token=$token';
      debugPrint('[CoordWS] Connecting to coordination/$matchId');

      _channel = WebSocketChannel.connect(Uri.parse(url));

      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );

      _isConnected = true;
      _reconnectAttempts = 0;
      _startPingTimer();

      _eventController.add(
        CoordinationConnectionEvent(isConnected: true),
      );

      debugPrint('[CoordWS] Connected to coordination/$matchId');
      return true;
    } catch (e) {
      debugPrint('[CoordWS] Connection failed: $e');
      _scheduleReconnect();
      return false;
    }
  }

  void _onMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String) as Map<String, dynamic>;
      final type = data['type'] as String?;

      switch (type) {
        case 'coordination_update':
          _eventController.add(CoordinationUpdateEvent(data: data));
          break;
        case 'partner_ready':
          final userId = data['user_id'] as int? ?? 0;
          _eventController.add(PartnerReadyEvent(userId: userId));
          break;
        case 'blitz_started':
          _eventController.add(
            BlitzStartedEvent(blitzData: data['blitz'] as Map<String, dynamic>? ?? {}),
          );
          break;
        case 'pong':
          // Keep-alive response, ignore
          break;
        case 'error':
          _eventController.add(
            CoordinationErrorEvent(message: data['message'] as String? ?? 'Unknown error'),
          );
          break;
        default:
          debugPrint('[CoordWS] Unknown event type: $type');
      }
    } catch (e) {
      debugPrint('[CoordWS] Failed to parse message: $e');
    }
  }

  void _onError(Object error) {
    debugPrint('[CoordWS] Error: $error');
    _isConnected = false;
    _eventController.add(
      CoordinationConnectionEvent(isConnected: false, error: error.toString()),
    );
    _scheduleReconnect();
  }

  void _onDone() {
    debugPrint('[CoordWS] Connection closed');
    _isConnected = false;
    _pingTimer?.cancel();
    _eventController.add(
      CoordinationConnectionEvent(isConnected: false),
    );
    if (!_isDisposed) {
      _scheduleReconnect();
    }
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isConnected) {
        _send({'type': 'ping'});
      }
    });
  }

  /// Exponential backoff reconnect: min(1000 * 2^attempts, 30000)ms.
  void _scheduleReconnect() {
    if (_isDisposed) return;

    _reconnectTimer?.cancel();

    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('[CoordWS] Max reconnect attempts reached');
      _eventController.add(
        CoordinationErrorEvent(
          message: 'Unable to connect after $_maxReconnectAttempts attempts',
        ),
      );
      return;
    }

    _reconnectAttempts++;
    final delayMs = math.min(
      1000 * math.pow(2, _reconnectAttempts).toInt(),
      _maxBackoffMs,
    );
    debugPrint('[CoordWS] Scheduling reconnect attempt $_reconnectAttempts in ${delayMs}ms');

    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!_isDisposed && !_isConnected) {
        connect();
      }
    });
  }

  void _send(Map<String, dynamic> data) {
    if (_isConnected && _channel != null) {
      try {
        _channel!.sink.add(jsonEncode(data));
      } catch (e) {
        debugPrint('[CoordWS] Failed to send: $e');
      }
    }
  }

  /// Disconnect from the coordination WebSocket.
  void disconnect() {
    _isDisposed = true;
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _isConnected = false;
  }

  /// Dispose all resources.
  void dispose() {
    disconnect();
    _eventController.close();
  }
}
