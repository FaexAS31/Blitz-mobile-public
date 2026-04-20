import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';

/// A banner that overlays the app content when connectivity is lost.
///
/// Wrap your MaterialApp or top-level widget with this to show a persistent
/// "No internet connection" banner when offline.
class ConnectivityBanner extends ConsumerStatefulWidget {
  const ConnectivityBanner({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ConnectivityBanner> createState() => _ConnectivityBannerState();
}

class _ConnectivityBannerState extends ConsumerState<ConnectivityBanner> {
  bool _showBanner = false;
  bool _wasDisconnected = false;
  StreamSubscription<bool>? _subscription;

  @override
  void initState() {
    super.initState();
    final connectivity = ref.read(connectivityServiceProvider);
    _showBanner = !connectivity.isConnected;

    _subscription = connectivity.onConnectivityChanged.listen((connected) {
      if (!mounted) return;
      if (!connected) {
        setState(() {
          _showBanner = true;
          _wasDisconnected = true;
        });
      } else {
        // Show "Back online" briefly before hiding
        if (_wasDisconnected) {
          setState(() => _showBanner = true);
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              setState(() {
                _showBanner = false;
                _wasDisconnected = false;
              });
            }
          });
        } else {
          setState(() => _showBanner = false);
        }
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = ref.watch(connectivityServiceProvider);
    final isConnected = connectivity.isConnected;

    return Column(
      children: [
        // Banner
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: _showBanner ? null : 0,
          child: _showBanner
              ? Material(
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 4,
                      bottom: 8,
                      left: 16,
                      right: 16,
                    ),
                    color: isConnected
                        ? AppColors.accentGreen
                        : const Color(0xFF64748B),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isConnected ? LucideIcons.wifi : LucideIcons.wifiOff,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isConnected
                              ? 'De vuelta en línea'
                              : 'Sin conexión a internet',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        // App content
        Expanded(child: widget.child),
      ],
    );
  }
}
