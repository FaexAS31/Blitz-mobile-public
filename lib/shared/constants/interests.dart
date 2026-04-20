/// Canonical profile interests — 12 items used for registration and profile setup.
/// Shared between RegisterScreen and ProfileSetupScreen.
class Interest {
  const Interest(this.emoji, this.label, this.id);
  final String emoji;
  final String label;
  final String id;
}

const List<Interest> profileInterests = [
  Interest('\u{1f3ae}', 'Gaming', 'gaming'),
  Interest('\u{1f3b5}', 'Music', 'music'),
  Interest('\u{2615}', 'Coffee', 'coffee'),
  Interest('\u{1f3c3}', 'Fitness', 'fitness'),
  Interest('\u{1f354}', 'Food', 'food'),
  Interest('\u{1f4da}', 'Reading', 'reading'),
  Interest('\u{1f3a8}', 'Art', 'art'),
  Interest('\u{1f3ac}', 'Movies', 'movies'),
  Interest('\u{1f4bb}', 'Tech', 'tech'),
  Interest('\u{1f3d5}\u{fe0f}', 'Outdoors', 'outdoors'),
  Interest('\u{1f3af}', 'Sports', 'sports'),
  Interest('\u{1f4f8}', 'Photography', 'photography'),
];
