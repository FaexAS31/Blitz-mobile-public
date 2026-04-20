import 'package:flutter/services.dart';

/// Service for managing haptic feedback throughout the app.
///
/// Usage:
/// ```dart
/// // Light feedback for subtle interactions
/// HapticService.light();
///
/// // Medium feedback for confirmations
/// HapticService.medium();
///
/// // Heavy feedback for important events like matches
/// HapticService.heavy();
///
/// // Selection click for toggles and selections
/// HapticService.selection();
/// ```
class HapticService {
  HapticService._();

  static bool _enabled = true;

  /// Enable or disable haptic feedback globally.
  static void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  /// Whether haptic feedback is enabled.
  static bool get isEnabled => _enabled;

  /// Light impact feedback.
  /// Use for: subtle interactions, hover effects, light taps.
  static Future<void> light() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
  }

  /// Medium impact feedback.
  /// Use for: button taps, confirmations, swipe actions.
  static Future<void> medium() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Heavy impact feedback.
  /// Use for: important events, matches, errors, deletions.
  static Future<void> heavy() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
  }

  /// Selection click feedback.
  /// Use for: toggles, radio buttons, checkboxes, tab switches.
  static Future<void> selection() async {
    if (!_enabled) return;
    await HapticFeedback.selectionClick();
  }

  /// Vibration feedback (longer than impact).
  /// Use for: notifications, alerts.
  static Future<void> vibrate() async {
    if (!_enabled) return;
    await HapticFeedback.vibrate();
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Contextual haptics for specific actions
  // ─────────────────────────────────────────────────────────────────────────────

  /// Haptic for swiping cards (like/skip).
  static Future<void> swipe() async {
    await light();
  }

  /// Haptic for liking a group.
  static Future<void> like() async {
    await medium();
  }

  /// Haptic for skipping a group.
  static Future<void> skip() async {
    await light();
  }

  /// Haptic for a successful match.
  static Future<void> match() async {
    await heavy();
    // Double tap for emphasis
    await Future.delayed(const Duration(milliseconds: 100));
    await medium();
  }

  /// Haptic for sending a message.
  static Future<void> messageSent() async {
    await light();
  }

  /// Haptic for receiving a message.
  static Future<void> messageReceived() async {
    await selection();
  }

  /// Haptic for button tap.
  static Future<void> buttonTap() async {
    await selection();
  }

  /// Haptic for navigation (tab change, page transition).
  static Future<void> navigate() async {
    await selection();
  }

  /// Haptic for error feedback.
  static Future<void> error() async {
    await heavy();
  }

  /// Haptic for success feedback.
  static Future<void> success() async {
    await medium();
  }

  /// Haptic for pull-to-refresh.
  static Future<void> refresh() async {
    await medium();
  }

  /// Haptic for starting a recording.
  static Future<void> recordStart() async {
    await medium();
  }

  /// Haptic for stopping a recording.
  static Future<void> recordStop() async {
    await light();
  }
}
