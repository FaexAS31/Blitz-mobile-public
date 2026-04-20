import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Activity tags for Blitz sessions.
/// Each tag represents an activity intention that groups can select.
class ActivityTag {
  final String id;
  final String label;
  final String emoji;
  final IconData icon;
  final Color color;

  const ActivityTag({
    required this.id,
    required this.label,
    required this.emoji,
    required this.icon,
    required this.color,
  });
}

/// Predefined activity tags.
class ActivityTags {
  ActivityTags._();

  static const coffee = ActivityTag(
    id: 'coffee',
    label: 'Coffee',
    emoji: '\u2615',
    icon: LucideIcons.coffee,
    color: Color(0xFF8B4513),
  );

  static const food = ActivityTag(
    id: 'food',
    label: 'Food',
    emoji: '\u{1F374}',
    icon: LucideIcons.utensils,
    color: Color(0xFFFF6B6B),
  );

  static const drinks = ActivityTag(
    id: 'drinks',
    label: 'Drinks',
    emoji: '\u{1F378}',
    icon: LucideIcons.wine,
    color: Color(0xFF9B59B6),
  );

  static const party = ActivityTag(
    id: 'party',
    label: 'Party',
    emoji: '\u{1F389}',
    icon: LucideIcons.partyPopper,
    color: Color(0xFFE91E63),
  );

  static const sports = ActivityTag(
    id: 'sports',
    label: 'Sports',
    emoji: '\u{26BD}',
    icon: LucideIcons.trophy,
    color: Color(0xFF27AE60),
  );

  static const fitness = ActivityTag(
    id: 'fitness',
    label: 'Fitness',
    emoji: '\u{1F3C3}',
    icon: LucideIcons.dumbbell,
    color: Color(0xFF3498DB),
  );

  static const gaming = ActivityTag(
    id: 'gaming',
    label: 'Gaming',
    emoji: '\u{1F3AE}',
    icon: LucideIcons.gamepad2,
    color: Color(0xFF8E44AD),
  );

  static const music = ActivityTag(
    id: 'music',
    label: 'Music',
    emoji: '\u{1F3B5}',
    icon: LucideIcons.music,
    color: Color(0xFFE74C3C),
  );

  static const outdoors = ActivityTag(
    id: 'outdoors',
    label: 'Outdoors',
    emoji: '\u{1F333}',
    icon: LucideIcons.trees,
    color: Color(0xFF2ECC71),
  );

  static const study = ActivityTag(
    id: 'study',
    label: 'Study',
    emoji: '\u{1F4DA}',
    icon: LucideIcons.bookOpen,
    color: Color(0xFF1ABC9C),
  );

  static const chill = ActivityTag(
    id: 'chill',
    label: 'Chill',
    emoji: '\u{1F60E}',
    icon: LucideIcons.sofa,
    color: Color(0xFF95A5A6),
  );

  static const explore = ActivityTag(
    id: 'explore',
    label: 'Explore',
    emoji: '\u{1F5FA}',
    icon: LucideIcons.compass,
    color: Color(0xFFF39C12),
  );

  /// All available activity tags.
  static const List<ActivityTag> all = [
    coffee,
    food,
    drinks,
    party,
    sports,
    fitness,
    gaming,
    music,
    outdoors,
    study,
    chill,
    explore,
  ];

  /// Get activity tag by ID.
  static ActivityTag? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    try {
      return all.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Get activity tag by label (case-insensitive).
  static ActivityTag? byLabel(String? label) {
    if (label == null || label.isEmpty) return null;
    try {
      return all.firstWhere((t) => t.label.toLowerCase() == label.toLowerCase());
    } catch (_) {
      return null;
    }
  }
}
