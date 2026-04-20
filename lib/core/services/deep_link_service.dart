import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// Bridges incoming `squadup://` URIs to GoRouter.
///
/// Without this, Flutter/GoRouter receives the raw URI (e.g.
/// `squadup://subscription/success`) as a location and fails with
/// `GoException: no routes for location`. This service strips scheme/host
/// and hands the path to GoRouter so custom-scheme links (Stripe redirect,
/// etc.) reach the right screen.
class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;
  GoRouter? _router;

  Future<void> attach(GoRouter router) async {
    _router = router;

    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) {
        _handleUri(initial);
      }
    } catch (e) {
      debugPrint('[DeepLink] getInitialLink failed: $e');
    }

    _sub?.cancel();
    _sub = _appLinks.uriLinkStream.listen(
      _handleUri,
      onError: (e) => debugPrint('[DeepLink] stream error: $e'),
    );
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
    _router = null;
  }

  void _handleUri(Uri uri) {
    final router = _router;
    if (router == null) return;

    final location = _toRouterLocation(uri);
    debugPrint('[DeepLink] $uri -> $location');
    if (location == null) return;

    router.go(location);
  }

  /// Convert a `squadup://<host>/<path>` URI into a GoRouter location.
  ///
  /// URIs with custom schemes parse the first segment as host; GoRouter
  /// needs `/host/path`. We fall back to the subscription-success screen
  /// when the scheme is present but the path is malformed, so a slightly
  /// garbled Stripe redirect still lands somewhere sensible.
  String? _toRouterLocation(Uri uri) {
    if (uri.scheme != 'squadup') return null;

    final segments = <String>[
      if (uri.host.isNotEmpty) uri.host,
      ...uri.pathSegments,
    ];
    if (segments.isEmpty) return '/';

    final path = '/${segments.join('/')}';

    if (_looksLikeSubscriptionSuccess(segments)) {
      return '/subscription/success';
    }
    if (_looksLikeSubscriptionCancel(segments)) {
      return '/subscription/cancel';
    }
    return path;
  }

  bool _looksLikeSubscriptionSuccess(List<String> segs) {
    if (segs.length < 2) return false;
    final host = segs[0].toLowerCase();
    final sub = segs[1].toLowerCase();
    final subscriptionHost = host.contains('subs') || host.contains('susc');
    return subscriptionHost && sub == 'success';
  }

  bool _looksLikeSubscriptionCancel(List<String> segs) {
    if (segs.length < 2) return false;
    final host = segs[0].toLowerCase();
    final sub = segs[1].toLowerCase();
    final subscriptionHost = host.contains('subs') || host.contains('susc');
    return subscriptionHost && sub == 'cancel';
  }
}
