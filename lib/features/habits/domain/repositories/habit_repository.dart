import 'package:himmah/core/error/result.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';

/// Repository contract for the [Habit] aggregate (ADR-008).
/// Conventions: see `GoalRepository` (goals feature).
abstract interface class HabitRepository {
  /// Live view of all active (non-archived, non-deleted) habits.
  Stream<List<Habit>> watchActiveHabits();

  /// Live view of one habit; emits nothing further after deletion.
  Stream<Habit> watchHabit(String habitId);

  /// Fetches one habit; fails with a `StorageFailure` when absent.
  FutureResult<Habit> getById(String habitId);

  /// Creates or updates [habit]; echoes the persisted entity.
  FutureResult<Habit> upsert(Habit habit);

  /// Soft-deletes the habit (tombstone at [deletedAt] from the use
  /// case's `DomainClock`).
  FutureResult<void> softDelete(
    String habitId, {
    required DateTime deletedAt,
  });
}
