/// The goal-details read and action paths (Milestone 1, Slice 3).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:himmah/core/di/providers.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/usecases/log_goal_progress.dart';
import 'package:himmah/features/goals/presentation/providers/goal_form_providers.dart';

/// How many recent entries the activity section shows.
const int kRecentActivityLimit = 10;

/// The [LogGoalProgress] use case bound to the live repository and clock.
final logGoalProgressProvider = Provider<LogGoalProgress>(
  (ref) => LogGoalProgress(
    repository: ref.watch(goalLogRepositoryProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    clock: ref.watch(domainClockProvider),
  ),
);

/// Live view of one goal. Unlike the edit form's one-shot read, details
/// is a *watch*: archiving, logging, and edits made elsewhere reflect
/// immediately. Auto-retry is disabled for the same reason as the list —
/// repository stream errors are non-transient, so retry is the user's
/// explicit action.
final goalDetailsProvider = StreamProvider.family<Goal, String>(
  (ref, goalId) => ref.watch(goalRepositoryProvider).watchGoal(goalId),
  retry: (retryCount, error) => null,
);

/// The goal's most recent activity, newest first.
final recentGoalLogsProvider =
    StreamProvider.family<List<GoalLog>, String>(
  (ref, goalId) => ref
      .watch(goalLogRepositoryProvider)
      .watchLogsForGoal(goalId, limit: kRecentActivityLimit),
  retry: (retryCount, error) => null,
);

/// Today's log for a goal, derived from the activity stream and the
/// domain clock — `null` when today is unlogged.
///
/// Derived rather than separately fetched so the "done today" state and
/// the activity list can never disagree.
final todayGoalLogProvider = Provider.family<GoalLog?, String>(
  (ref, goalId) {
    final today = ref.watch(domainClockProvider).today();
    final logs = ref.watch(recentGoalLogsProvider(goalId)).value;
    if (logs == null) {
      return null;
    }
    for (final log in logs) {
      if (log.localDate == today) {
        return log;
      }
    }
    return null;
  },
);

/// Action controller for the details screen.
///
/// A plain (non-family) notifier taking `goalId` per call: only one
/// details screen is active at a time, so per-goal controller instances
/// would add machinery without behavior. State is the in-flight
/// indicator; outcomes are returned so failures surface as transient
/// messages instead of sticky state.
class GoalDetailsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Records today's completion for [goalId].
  Future<Result<GoalLog>> markTodayDone(String goalId) =>
      _run(() => ref.read(logGoalProgressProvider).markTodayDone(goalId));

  /// Withdraws today's entry for [goalId].
  Future<Result<void>> undoToday(String goalId) =>
      _run(() => ref.read(logGoalProgressProvider).undoToday(goalId));

  /// Archives an active goal, or restores an archived one.
  ///
  /// Implemented through `SaveGoal.update` rather than a dedicated use
  /// case: archiving is a lifecycle field change, and the update path
  /// already owns envelope stamping and sync enqueueing.
  Future<Result<Goal>> toggleArchive(Goal goal) => _run(
        () => ref.read(saveGoalProvider).update(
              goal.copyWith(
                lifecycle: goal.lifecycle == Lifecycle.archived
                    ? Lifecycle.active
                    : Lifecycle.archived,
              ),
            ),
      );

  Future<Result<T>> _run<T>(FutureResult<T> Function() action) async {
    state = const AsyncLoading<void>();
    final result = await action();
    state = const AsyncData<void>(null);
    return result;
  }
}

/// The details screen's action controller.
final goalDetailsControllerProvider =
    AsyncNotifierProvider<GoalDetailsController, void>(
  GoalDetailsController.new,
);
