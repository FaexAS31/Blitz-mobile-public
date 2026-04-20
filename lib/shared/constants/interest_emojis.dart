/// Emoji mapping for user interests.
/// Used across match detail, match list, profile, and group screens.
const Map<String, String> interestEmojis = {
  'Gaming': '\u{1f3ae}',       // 🎮
  'Music': '\u{1f3b5}',        // 🎵
  'Coffee': '\u{2615}',        // ☕
  'Fitness': '\u{1f4aa}',      // 💪
  'Food': '\u{1f374}',         // 🍴
  'Reading': '\u{1f4da}',      // 📚
  'Art': '\u{1f3a8}',          // 🎨
  'Movies': '\u{1f3ac}',       // 🎬
  'Tech': '\u{1f4bb}',         // 💻
  'Outdoors': '\u{1f333}',     // 🌳
  'Sports': '\u{26bd}',        // ⚽
  'Photography': '\u{1f4f7}',  // 📷
  'Travel': '\u{2708}',        // ✈️
  'Dancing': '\u{1f483}',      // 💃
  'Cooking': '\u{1f468}\u{200d}\u{1f373}', // 👨‍🍳
  'Hiking': '\u{1f97e}',       // 🥾
};

/// Get emoji for an interest name (case-insensitive fuzzy match).
String getInterestEmoji(String interest) {
  // Try exact match first (capitalized)
  final capitalized = interest.isNotEmpty
      ? '${interest[0].toUpperCase()}${interest.substring(1).toLowerCase()}'
      : interest;
  if (interestEmojis.containsKey(capitalized)) {
    return interestEmojis[capitalized]!;
  }

  // Try contains match (for compound interests like "Indie Rock")
  final lower = interest.toLowerCase();
  for (final entry in interestEmojis.entries) {
    if (lower.contains(entry.key.toLowerCase())) {
      return entry.value;
    }
  }

  return '\u{2728}'; // ✨ default
}
