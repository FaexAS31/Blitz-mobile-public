import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/blitz_providers.dart';
import 'blitz_start_screen.dart';
import 'blitz_live_screen.dart';
import 'blitz_results_screen.dart';

/// Tracks whether we should show results after a blitz ends.
final _showResultsProvider = StateProvider<bool>((ref) => false);

/// Root screen for the Blitz tab.
/// Shows BlitzStartScreen when no session is active,
/// BlitzLiveScreen when a session is running,
/// BlitzResultsScreen after a session ends with matches.
class BlitzTabScreen extends ConsumerWidget {
  const BlitzTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeBlitzAsync = ref.watch(activeBlitzProvider);
    final showResults = ref.watch(_showResultsProvider);

    // Track transition from active → inactive to trigger results
    ref.listen(activeBlitzProvider, (previous, next) {
      final wasActive = previous?.valueOrNull?.isActive ?? false;
      final isActive = next.valueOrNull?.isActive ?? false;

      if (wasActive && !isActive) {
        // Blitz just ended — show results
        ref.read(_showResultsProvider.notifier).state = true;
      }
    });

    if (showResults) {
      return BlitzResultsScreen(
        onNewBlitz: () {
          ref.read(_showResultsProvider.notifier).state = false;
          ref.invalidate(activeBlitzProvider);
        },
      );
    }

    return activeBlitzAsync.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFF6B6B),
          ),
        ),
      ),
      error: (_, _) => const BlitzStartScreen(),
      data: (activeBlitz) {
        if (activeBlitz != null && activeBlitz.isActive) {
          return const BlitzLiveScreen();
        }
        return const BlitzStartScreen();
      },
    );
  }
}
