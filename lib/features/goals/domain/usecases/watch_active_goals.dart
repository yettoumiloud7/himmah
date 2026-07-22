import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';

/// Streams the user's active goals, priority-ordered — the goal list's
/// single read path (System Architecture §2.5: presentation depends on
/// use cases, never on repositories directly).
///
/// Deliberately thin today; list-level policy that belongs to neither the
/// repository nor the UI (Slice 7's search/filter/sort composition) lands
/// here without touching either neighbor.
class WatchActiveGoals {
  /// Creates the use case over its repository.
  const WatchActiveGoals(this._repository);

  final GoalRepository _repository;

  /// Live, priority-ordered active goals (tombstones and archived goals
  /// already filtered by the repository contract).
  Stream<List<Goal>> call() => _repository.watchActiveGoals();
}
