/// The period a habit's completion quota applies to (PRD FR-4.1;
/// Hive typeId: `HiveTypeIds.habitFrequency`).
///
/// A habit's schedule is *frequency + quota* ("3× per week"), which is a
/// different concept from a goal's `Recurrence` (*which* days) — a weekly
/// habit with target 3 may be satisfied on any three days. Preferred days,
/// when the user has them, are informational (`Habit.preferredWeekdays`)
/// and drive reminders, not correctness.
enum HabitFrequency {
  /// Quota resets every local calendar day.
  daily,

  /// Quota applies per calendar week.
  weekly,

  /// Quota applies per calendar month.
  monthly,
}
