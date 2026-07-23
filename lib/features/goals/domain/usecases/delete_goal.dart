import 'package:himmah/core/domain/domain_clock.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';

/// Soft-deletes a goal (Database Architecture §2.9.5).
///
/// The record is tombstoned, never erased: reads filter it out
/// immediately while the sync engine propagates the deletion to other
/// devices. The deletion instant comes from the injected clock — the
/// repository never reads time itself.
class DeleteGoal {
  /// Creates the use case over its collaborators.
  const DeleteGoal({
    required GoalRepository repository,
    required DomainClock clock,
  })  : _repository = repository,
        _clock = clock;

  final GoalRepository _repository;
  final DomainClock _clock;

  /// Tombstones the goal identified by [goalId].
  FutureResult<void> call(String goalId) =>
      _repository.softDelete(goalId, deletedAt: _clock.nowUtc());
}
