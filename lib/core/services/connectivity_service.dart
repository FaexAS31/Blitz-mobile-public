import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Service that monitors network connectivity and exposes a stream of status changes.
class ConnectivityService {
  ConnectivityService() {
    _subscription = Connectivity().onConnectivityChanged.listen(_onChanged);
  }

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final _controller = StreamController<bool>.broadcast();
  bool _isConnected = true;

  /// Whether the device currently has a network connection.
  bool get isConnected => _isConnected;

  /// Stream of connectivity changes (true = connected, false = disconnected).
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void _onChanged(List<ConnectivityResult> results) {
    final connected = results.any((r) => r != ConnectivityResult.none);
    if (connected != _isConnected) {
      _isConnected = connected;
      _controller.add(connected);
      debugPrint('[Connectivity] ${connected ? "Connected" : "Disconnected"}');
    }
  }

  /// Check current connectivity status.
  Future<bool> checkConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    _isConnected = results.any((r) => r != ConnectivityResult.none);
    return _isConnected;
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
