import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for managing sound effects throughout the app.
///
/// Uses system sounds to avoid bundling audio files.
/// Sound effects can be toggled in settings.
///
/// Usage:
/// ```dart
/// final soundService = SoundService();
/// await soundService.initialize();
///
/// // Play sounds
/// await soundService.playMatch();
/// await soundService.playMessageSent();
/// await soundService.playLike();
/// ```
class SoundService {
  SoundService._internal();
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;

  static const String _enabledKey = 'sound_effects_enabled';

  bool _enabled = true;
  bool _initialized = false;

  /// Whether sound effects are enabled.
  bool get isEnabled => _enabled;

  /// Initialize the sound service.
  Future<void> initialize() async {
    if (_initialized) return;

    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_enabledKey) ?? true;
    _initialized = true;
  }

  /// Enable or disable sound effects.
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, enabled);
  }

  /// Toggle sound effects on/off.
  Future<void> toggle() async {
    await setEnabled(!_enabled);
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Sound Effects using System Sounds
  // ─────────────────────────────────────────────────────────────────────────────

  /// Play a click sound for button taps.
  Future<void> playClick() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when a match is made.
  /// Uses multiple clicks for a celebration effect.
  Future<void> playMatch() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
    await Future.delayed(const Duration(milliseconds: 100));
    await SystemSound.play(SystemSoundType.click);
    await Future.delayed(const Duration(milliseconds: 100));
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when sending a message.
  Future<void> playMessageSent() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when receiving a message.
  Future<void> playMessageReceived() async {
    if (!_enabled) return;
    // Alert sound is not available on all platforms, fallback to click
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when liking a group.
  Future<void> playLike() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when skipping a group.
  Future<void> playSkip() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound for navigation (tab changes).
  Future<void> playNavigate() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a success sound.
  Future<void> playSuccess() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
    await Future.delayed(const Duration(milliseconds: 150));
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play an error sound.
  Future<void> playError() async {
    if (!_enabled) return;
    // Play rapid clicks to indicate error
    await SystemSound.play(SystemSoundType.click);
    await Future.delayed(const Duration(milliseconds: 80));
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when starting recording.
  Future<void> playRecordStart() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a sound when stopping recording.
  Future<void> playRecordStop() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
    await Future.delayed(const Duration(milliseconds: 100));
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a notification sound.
  Future<void> playNotification() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  /// Play a refresh complete sound.
  Future<void> playRefreshComplete() async {
    if (!_enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }
}
