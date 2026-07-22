/// Stored lifecycle of a user-managed entity — shared by goals and habits
/// (Hive typeId: `HiveTypeIds.lifecycle`).
///
/// Deliberately minimal: day-level states the PRD names ("Completed Today",
/// "Missed", "Overdue") are **derived** from logs plus the schedule at read
/// time, never stored — storing derived state is how trackers drift into
/// inconsistency (Task 5, Design Decision recorded in the close-out).
enum Lifecycle {
  /// Actively tracked; appears on the dashboard and in schedules.
  active,

  /// Archived by the user; retained with full history, hidden from
  /// day-to-day views. Distinct from soft-deletion (`SyncMeta.isDeleted`).
  archived,
}
