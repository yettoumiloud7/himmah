import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';

/// Repository contract for [GoalLog] facts (ADR-008). Conventions: see
/// `GoalRepository`. Logs are the KPI engine's and history views' read
/// source; misses are the *absence* of a log and are never stored.
abstract interface class GoalLogRepository {
  /// Live history for one goal, newest first; [limit] caps the window
  /// (null = unbounded — prefer a limit on unbounded LazyBox history).
  Stream<List<GoalLog>> watchLogsForGoal(String goalId, {int? limit});

  /// Live view of every goal log on [date] — feeds "today" status
  /// derivation across all goals.
  Stream<List<GoalLog>> watchLogsOn(LocalDate date);

  /// One-shot range read ([from]..[to] inclusive) for reports and KPI
  /// recomputes.
  FutureResult<List<GoalLog>> getLogsInRange(LocalDate from, LocalDate to);

  /// Records or corrects a completion fact; echoes the persisted log.
  FutureResult<GoalLog> upsert(GoalLog log);

  /// Soft-deletes a log (tombstone at [deletedAt] from the use case's
  /// `DomainClock`).
  FutureResult<void> softDelete(String logId, {required DateTime deletedAt});
}
