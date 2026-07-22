/// Recorded outcome of a single goal/habit log entry — shared by
/// `GoalLog` and `HabitLog` (Hive typeId: `HiveTypeIds.completionStatus`).
///
/// **"Missed" is intentionally absent:** a miss is the *absence* of a log
/// for a scheduled day, computed at read time. Recording misses would
/// require writing negative facts for every user × entity × day — and would
/// contradict the product's no-punishment philosophy by materializing
/// failure records.
enum CompletionStatus {
  /// Fully completed (completion percentage is 100 by invariant).
  completed,

  /// Partially completed (completion percentage 1–99 by invariant).
  partial,

  /// Intentionally skipped (percentage 0 by invariant); an optional reason
  /// may accompany it. A skip is a conscious decision, not a miss — streak
  /// logic treats them differently (PRD FR-4.2).
  skipped,
}
