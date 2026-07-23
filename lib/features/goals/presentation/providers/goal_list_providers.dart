/// The goal-list read path: use case → stream → `AsyncValue` for the UI.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:himmah/core/di/providers.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/usecases/watch_active_goals.dart';


/// The [WatchActiveGoals] use case bound to the live repository.
final watchActiveGoalsProvider = Provider<WatchActiveGoals>(
  (ref) => WatchActiveGoals(ref.watch(goalRepositoryProvider)),
);

/// The live active-goal list. `StreamProvider` maps the three UI states
/// directly: `AsyncLoading` (first frame), `AsyncError` (a `Failure`
/// surfaced by the repository stream), `AsyncData` (possibly empty —
/// the empty state is data, not an error).
/// Automatic retry is disabled: repository stream errors are documented
/// as non-transient (`FailureStream` — the stream closes after the first
/// failure), so Riverpod 3's default backoff-retry would only flicker the
/// UI between loading and error. Retry is the **user's explicit action**
/// (the error state's button → `ref.invalidate`).
final activeGoalsProvider = StreamProvider<List<Goal>>(
  (ref) => ref.watch(watchActiveGoalsProvider)(),
  retry: (retryCount, error) => null,
);
