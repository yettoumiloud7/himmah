import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/domain_clock.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/repositories/goal_log_repository.dart';

/// Records and withdraws a goal's daily completion (Milestone 1, Slice 3).
///
/// Identity and time are owned here, never by entities or repositories
/// (`DomainClock` rule): the use case mints the UUIDv7, resolves "today"
/// in the device's local calendar, and stamps every envelope.
///
/// **Idempotence per day** is the load-bearing behavior: tapping "done"
/// twice must not create two facts for the same date, because logs are
/// what the KPI engine and streaks will later count. [markTodayDone]
/// therefore reads the day's existing entry first and updates it in place.
///
/// Results are matched with `switch` rather than `fold`, because these
/// flows chain asynchronous repository calls while `fold` requires both
/// branches to share a single return type.
class LogGoalProgress {
  /// Creates the use case over its collaborators.
  const LogGoalProgress({
    required GoalLogRepository repository,
    required IdGenerator idGenerator,
    required DomainClock clock,
  })  : _repository = repository,
        _ids = idGenerator,
        _clock = clock;

  final GoalLogRepository _repository;
  final IdGenerator _ids;
  final DomainClock _clock;

  /// Records today's completion for [goalId], or updates the existing
  /// entry in place when the day is already logged.
  FutureResult<GoalLog> markTodayDone(String goalId) async {
    final today = _clock.today();
    final now = _clock.nowUtc();

    final existing = await _todayLog(goalId, today);
    switch (existing) {
      case Failed<GoalLog?>(:final failure):
        return Failed<GoalLog>(failure);
      case Success<GoalLog?>(:final value):
        final log = value == null
            ? GoalLog(
                id: _ids.newId(),
                meta: SyncMeta.create(now),
                goalId: goalId,
                localDate: today,
                status: CompletionStatus.completed,
                loggedAt: now,
              )
            : value.copyWith(
                meta: value.meta.touch(now),
                status: CompletionStatus.completed,
                completionPct: 100,
                skipReason: null,
                loggedAt: now,
              );
        return _repository.upsert(log);
    }
  }

  /// Withdraws today's entry for [goalId] (soft-delete tombstone).
  ///
  /// Succeeds silently when nothing is logged: undo is a corrective
  /// gesture, and reporting "nothing to undo" as a failure would surface
  /// an error the user cannot act on.
  FutureResult<void> undoToday(String goalId) async {
    final existing = await _todayLog(goalId, _clock.today());
    switch (existing) {
      case Failed<GoalLog?>(:final failure):
        return Failed<void>(failure);
      case Success<GoalLog?>(:final value):
        if (value == null) {
          return const Success<void>(null);
        }
        return _repository.softDelete(value.id, deletedAt: _clock.nowUtc());
    }
  }

  /// Today's log for [goalId], or `null` when the day is unlogged.
  FutureResult<GoalLog?> todayLog(String goalId) =>
      _todayLog(goalId, _clock.today());

  Future<Result<GoalLog?>> _todayLog(String goalId, LocalDate day) async {
    final result = await _repository.getLogsInRange(day, day);
    switch (result) {
      case Failed<List<GoalLog>>(:final failure):
        return Failed<GoalLog?>(failure);
      case Success<List<GoalLog>>(:final value):
        for (final log in value) {
          if (log.goalId == goalId) {
            return Success<GoalLog?>(log);
          }
        }
        return const Success<GoalLog?>(null);
    }
  }
}
