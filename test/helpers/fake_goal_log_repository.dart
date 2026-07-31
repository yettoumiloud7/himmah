import 'dart:async';

import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/repositories/goal_log_repository.dart';

/// In-memory [GoalLogRepository] for use-case and presentation tests:
/// real use cases run against it, only storage is faked. Honours the
/// contract — tombstones filtered, watches re-emit on every write.
class FakeGoalLogRepository implements GoalLogRepository {
  final Map<String, GoalLog> _logs = {};
  final StreamController<List<GoalLog>> _changes =
      StreamController<List<GoalLog>>.broadcast();

  /// Fails the next command with [failure] when set (error-path tests).
  Failure? failNextWith;

  /// Stored, non-deleted logs, newest first.
  List<GoalLog> get live {
    final logs = _logs.values.where((l) => !l.meta.isDeleted).toList()
      ..sort((a, b) => b.localDate.compareTo(a.localDate));
    return logs;
  }

  /// Seeds storage without emitting a change event.
  void seed(Iterable<GoalLog> logs) {
    for (final log in logs) {
      _logs[log.id] = log;
    }
  }

  /// Releases the change stream.
  Future<void> dispose() => _changes.close();

  Failure? _takeFailure() {
    final failure = failNextWith;
    failNextWith = null;
    return failure;
  }

  void _emit() => _changes.add(live);

  @override
  Stream<List<GoalLog>> watchLogsForGoal(String goalId, {int? limit}) {
    List<GoalLog> forGoal(List<GoalLog> all) {
      final matches =
          all.where((l) => l.goalId == goalId).toList(growable: false);
      return limit == null || matches.length <= limit
          ? matches
          : matches.sublist(0, limit);
    }

    return Stream<List<GoalLog>>.multi((controller) {
      controller.add(forGoal(live));
      final subscription =
          _changes.stream.listen((all) => controller.add(forGoal(all)));
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Stream<List<GoalLog>> watchLogsOn(LocalDate date) =>
      watchLogsForGoal('').map(
        (_) => live.where((l) => l.localDate == date).toList(growable: false),
      );

  @override
  FutureResult<List<GoalLog>> getLogsInRange(
    LocalDate from,
    LocalDate to,
  ) async {
    final failure = _takeFailure();
    if (failure != null) {
      return Failed<List<GoalLog>>(failure);
    }
    final matches = live
        .where(
          (l) =>
              l.localDate.compareTo(from) >= 0 &&
              l.localDate.compareTo(to) <= 0,
        )
        .toList(growable: false);
    return Success<List<GoalLog>>(matches);
  }

  @override
  FutureResult<GoalLog> upsert(GoalLog log) async {
    final failure = _takeFailure();
    if (failure != null) {
      return Failed<GoalLog>(failure);
    }
    _logs[log.id] = log;
    _emit();
    return Success<GoalLog>(log);
  }

  @override
  FutureResult<void> softDelete(
    String logId, {
    required DateTime deletedAt,
  }) async {
    final failure = _takeFailure();
    if (failure != null) {
      return Failed<void>(failure);
    }
    final log = _logs[logId];
    if (log == null) {
      return Failed<void>(StorageFailure(message: 'log not found: $logId'));
    }
    _logs[logId] = log.copyWith(meta: log.meta.tombstone(deletedAt));
    _emit();
    return const Success<void>(null);
  }
}
