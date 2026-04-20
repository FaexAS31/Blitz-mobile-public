import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _tutorialCompletedKey = 'tutorial_completed';

/// Provider for whether the onboarding tutorial has been completed.
final tutorialCompletedProvider =
    StateNotifierProvider<TutorialNotifier, bool>((ref) {
  return TutorialNotifier();
});

class TutorialNotifier extends StateNotifier<bool> {
  TutorialNotifier() : super(true) {
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_tutorialCompletedKey) ?? false;
  }

  Future<void> complete() async {
    state = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialCompletedKey, true);
  }

  Future<void> reset() async {
    state = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialCompletedKey, false);
  }
}
