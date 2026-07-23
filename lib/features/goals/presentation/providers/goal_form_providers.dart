/// The goal write path: use cases, the edited-goal lookup, and the form's
/// submission controller.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:himmah/core/di/providers.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/features/goals/domain/usecases/delete_goal.dart';
import 'package:himmah/features/goals/domain/usecases/save_goal.dart';

/// The [SaveGoal] use case bound to the live repository and clock.
final saveGoalProvider = Provider<SaveGoal>(
  (ref) => SaveGoal(
    repository: ref.watch(goalRepositoryProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    clock: ref.watch(domainClockProvider),
  ),
);

/// The [DeleteGoal] use case bound to the live repository and clock.
final deleteGoalProvider = Provider<DeleteGoal>(
  (ref) => DeleteGoal(
    repository: ref.watch(goalRepositoryProvider),
    clock: ref.watch(domainClockProvider),
  ),
);

/// Loads one goal for the edit screen. A one-shot read (not a watch):
/// the form owns its draft while open, so a live stream would fight the
/// user's in-progress edits.
final goalByIdProvider = FutureProvider.family<Goal, String>(
  (ref, goalId) async {
    final result = await ref.watch(goalRepositoryProvider).getById(goalId);
    return result.fold(
      onSuccess: (goal) => goal,
      onFailure: (failure) => throw failure,
    );
  },
);

/// Submission controller for the goal form.
///
/// State is the in-flight indicator only (`AsyncLoading` while a write is
/// running). Outcomes are **returned** to the caller rather than parked in
/// state, so a failed submit can surface as a SnackBar without leaving
/// stale error state behind for the next time the form opens.
class GoalFormController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Creates a new goal from validated form input.
  Future<Result<Goal>> create({
    required String title,
    required String description,
    required GoalCategory category,
    required GoalPriority priority,
    required Recurrence recurrence,
    required LocalDate startDate,
  }) =>
      _run(
        () => ref.read(saveGoalProvider).create(
              title: title,
              description: description,
              category: category,
              priority: priority,
              recurrence: recurrence,
              startDate: startDate,
            ),
      );

  /// Persists edits to an existing goal.
  ///
  /// Named `updateGoal`, not `update`: `AsyncNotifier` already defines a
  /// built-in `update()` for transforming state, and overriding it with a
  /// different signature is an invalid override.
  Future<Result<Goal>> updateGoal(Goal goal) =>
      _run(() => ref.read(saveGoalProvider).update(goal));

  /// Soft-deletes the goal identified by [goalId].
  Future<Result<void>> delete(String goalId) =>
      _run(() => ref.read(deleteGoalProvider)(goalId));

  Future<Result<T>> _run<T>(FutureResult<T> Function() action) async {
    state = const AsyncLoading<void>();
    final result = await action();
    state = const AsyncData<void>(null);
    return result;
  }
}

/// The goal form's submission controller.
final goalFormControllerProvider =
    AsyncNotifierProvider<GoalFormController, void>(GoalFormController.new);
