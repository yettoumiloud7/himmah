import 'dart:async';

import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';

/// In-memory [GoalRepository] for presentation tests: real use cases run
/// against it, only the storage boundary is faked. Honours the contract's
/// conventions — tombstones filtered, watches re-emit on every write.
class FakeGoalRepository implements GoalRepository {
  final Map<String, Goal> _goals = {};
  final StreamController<List<Goal>> _changes =
      StreamController<List<Goal>>.broadcast();

  /// Fails the next command with [failure] when set (error-path tests).
  Failure? failNextWith;

  /// Currently stored, non-deleted goals of any lifecycle.
  List<Goal> get live =>
      _goals.values.where((g) => !g.meta.isDeleted).toList(growable: false);

  /// Currently stored, non-deleted, active goals.
  List<Goal> get active => live
      .where((g) => g.lifecycle == Lifecycle.active)
      .toList(growable: false);

  /// Seeds storage without emitting a change event.
  void seed(Iterable<Goal> goals) {
    for (final goal in goals) {
      _goals[goal.id] = goal;
    }
  }

  /// Releases the change stream.
  Future<void> dispose() => _changes.close();

  void _emit() => _changes.add(live);

  Failure? _takeFailure() {
    final failure = failNextWith;
    failNextWith = null;
    return failure;
  }

  @override
  Stream<List<Goal>> watchActiveGoals() => _watchAll().map(
        (goals) => goals
            .where((g) => g.lifecycle == Lifecycle.active)
            .toList(growable: false),
      );

  /// Every live goal, now and on each change.
  Stream<List<Goal>> _watchAll() => Stream<List<Goal>>.multi((controller) {
        controller.add(live);
        final subscription = _changes.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

  @override
  Stream<List<Goal>> watchGoalsDueOn(LocalDate date) =>
      watchActiveGoals().map(
        (goals) => goals.where((g) => g.isDueOn(date)).toList(growable: false),
      );

  @override
  Stream<Goal> watchGoal(String goalId) => _watchAll()
      .map((goals) => goals.where((g) => g.id == goalId))
      .where((matches) => matches.isNotEmpty)
      .map((matches) => matches.first);

  @override
  FutureResult<Goal> getById(String goalId) async {
    final failure = _takeFailure();
    if (failure != null) {
      return Failed<Goal>(failure);
    }
    final goal = _goals[goalId];
    if (goal == null || goal.meta.isDeleted) {
      return Failed<Goal>(StorageFailure(message: 'goal not found: $goalId'));
    }
    return Success<Goal>(goal);
  }

  @override
  FutureResult<Goal> upsert(Goal goal) async {
    final failure = _takeFailure();
    if (failure != null) {
      return Failed<Goal>(failure);
    }
    _goals[goal.id] = goal;
    _emit();
    return Success<Goal>(goal);
  }

  @override
  FutureResult<void> softDelete(
    String goalId, {
    required DateTime deletedAt,
  }) async {
    final failure = _takeFailure();
    if (failure != null) {
      return Failed<void>(failure);
    }
    final goal = _goals[goalId];
    if (goal == null) {
      return Failed<void>(StorageFailure(message: 'goal not found: $goalId'));
    }
    _goals[goalId] = goal.copyWith(meta: goal.meta.tombstone(deletedAt));
    _emit();
    return const Success<void>(null);
  }
}
