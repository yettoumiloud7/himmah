import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/habits/domain/entities/habit_log.dart';

/// Repository contract for [HabitLog] facts (ADR-008). Conventions: see
/// `GoalRepository` (goals feature). The habit calendar heatmap, quota
/// math, and streaks all read through this contract.
abstract interface class HabitLogRepository {
  /// Live history for one habit within [from]..[to] (inclusive) — the
  /// completion-calendar window.
  Stream<List<HabitLog>> watchLogsForHabit(
    String habitId, {
    required LocalDate from,
    required LocalDate to,
  });

  /// Live view of every habit log on [date].
  Stream<List<HabitLog>> watchLogsOn(LocalDate date);

  /// One-shot range read for reports and KPI recomputes.
  FutureResult<List<HabitLog>> getLogsInRange(LocalDate from, LocalDate to);

  /// Records or corrects a completion fact; echoes the persisted log.
  FutureResult<HabitLog> upsert(HabitLog log);

  /// Soft-deletes a log (tombstone at [deletedAt]).
  FutureResult<void> softDelete(String logId, {required DateTime deletedAt});
}
