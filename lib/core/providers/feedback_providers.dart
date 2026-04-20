import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/haptic_service.dart';
import '../services/sound_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Haptic Feedback Provider
// ─────────────────────────────────────────────────────────────────────────────

const String _hapticEnabledKey = 'haptic_feedback_enabled';

/// Provider for haptic feedback enabled state.
final hapticEnabledProvider = StateNotifierProvider<HapticEnabledNotifier, bool>((ref) {
  return HapticEnabledNotifier();
});

class HapticEnabledNotifier extends StateNotifier<bool> {
  HapticEnabledNotifier() : super(true) {
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_hapticEnabledKey) ?? true;
    state = enabled;
    HapticService.setEnabled(enabled);
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    HapticService.setEnabled(enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticEnabledKey, enabled);
  }

  Future<void> toggle() async {
    await setEnabled(!state);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sound Effects Provider
// ─────────────────────────────────────────────────────────────────────────────

/// Provider for sound effects enabled state.
final soundEnabledProvider = StateNotifierProvider<SoundEnabledNotifier, bool>((ref) {
  return SoundEnabledNotifier();
});

class SoundEnabledNotifier extends StateNotifier<bool> {
  SoundEnabledNotifier() : super(true) {
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final soundService = SoundService();
    await soundService.initialize();
    state = soundService.isEnabled;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final soundService = SoundService();
    await soundService.setEnabled(enabled);
  }

  Future<void> toggle() async {
    await setEnabled(!state);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sound Service Provider
// ─────────────────────────────────────────────────────────────────────────────

/// Provider for the sound service instance.
final soundServiceProvider = Provider<SoundService>((ref) {
  return SoundService();
});
