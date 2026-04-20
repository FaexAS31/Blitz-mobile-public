import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary gradient
  static const Color gradientStart = Color(0xFFFF6B6B);
  static const Color gradientEnd = Color(0xFFFF8E53);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Text
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textPlaceholder = Color(0xFF9CA3AF);
  static const Color textWhite = Color(0xFFFFFFFF);

  // Backgrounds
  static const Color bgPage = Color(0xFFFFFFFF);
  static const Color bgCard = Color(0xFFF6F7F8);

  // Borders
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0xFFF3F4F6);

  // Accents
  static const Color accentCoral = Color(0xFFFF6B6B);
  static const Color accentGreen = Color(0xFF22C55E);
  static const Color accentIndigo = Color(0xFF6366F1);
  static const Color accentYellow = Color(0xFFFCD34D);

  // Badges
  static const Color badgeCoral = Color(0xFFFFF0F0);
  static const Color badgeGreen = Color(0xFFF0FDF4);
  static const Color badgeIndigo = Color(0xFFF0F5FF);
  static const Color badgeYellow = Color(0xFFFFFBEB);

  // ─── Dark palette ─────────────────────────────────────────────
  static const Color darkBgPage = Color(0xFF111827);
  static const Color darkBgCard = Color(0xFF1F2937);
  static const Color darkTextPrimary = Color(0xFFF3F4F6);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
  static const Color darkBorder = Color(0xFF374151);
  static const Color darkBorderSubtle = Color(0xFF1F2937);

  // Dark badges (dimmed variants)
  static const Color darkBadgeCoral = Color(0xFF3B1515);
  static const Color darkBadgeGreen = Color(0xFF14261A);
  static const Color darkBadgeIndigo = Color(0xFF1E1B4B);
  static const Color darkBadgeYellow = Color(0xFF2D2305);

  /// Returns a brightness-aware color set based on the current theme.
  static AppColorSet of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.dark ? _dark : _light;
  }

  static const _light = AppColorSet(
    bgPage: bgPage,
    bgCard: bgCard,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    textPlaceholder: textPlaceholder,
    border: border,
    borderSubtle: borderSubtle,
    badgeCoral: badgeCoral,
    badgeGreen: badgeGreen,
    badgeIndigo: badgeIndigo,
    badgeYellow: badgeYellow,
  );

  static const _dark = AppColorSet(
    bgPage: darkBgPage,
    bgCard: darkBgCard,
    textPrimary: darkTextPrimary,
    textSecondary: darkTextSecondary,
    textPlaceholder: Color(0xFF6B7280),
    border: darkBorder,
    borderSubtle: darkBorderSubtle,
    badgeCoral: darkBadgeCoral,
    badgeGreen: darkBadgeGreen,
    badgeIndigo: darkBadgeIndigo,
    badgeYellow: darkBadgeYellow,
  );
}

/// A set of context-aware colors (light or dark).
class AppColorSet {
  final Color bgPage;
  final Color bgCard;
  final Color textPrimary;
  final Color textSecondary;
  final Color textPlaceholder;
  final Color border;
  final Color borderSubtle;
  final Color badgeCoral;
  final Color badgeGreen;
  final Color badgeIndigo;
  final Color badgeYellow;

  const AppColorSet({
    required this.bgPage,
    required this.bgCard,
    required this.textPrimary,
    required this.textSecondary,
    required this.textPlaceholder,
    required this.border,
    required this.borderSubtle,
    required this.badgeCoral,
    required this.badgeGreen,
    required this.badgeIndigo,
    required this.badgeYellow,
  });
}
