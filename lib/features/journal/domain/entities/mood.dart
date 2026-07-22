/// A five-point mood scale shared by `JournalEntry` and `DailyCheckIn`
/// (PRD FR-8.1 mood indicator; Hive typeId: `HiveTypeIds.mood`).
///
/// Five points balance expressiveness against decision friction — the
/// calm, low-cognitive-load interaction the Himmah identity requires.
/// Presentation maps values to brand-appropriate indicators, never
/// judgmental language.
enum Mood {
  /// Very difficult day.
  veryLow,

  /// Below baseline.
  low,

  /// Neutral.
  neutral,

  /// Good.
  good,

  /// Excellent — alhamdulillah.
  excellent,
}
