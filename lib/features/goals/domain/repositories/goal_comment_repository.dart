import 'package:himmah/core/error/result.dart';
import 'package:himmah/features/goals/domain/entities/goal_comment.dart';

/// Repository contract for [GoalComment]s — the user's own reflections
/// and, on shared goals, the partner's encouragement (System Architecture
/// §2.9). Conventions: see `GoalRepository`. Partner comments arrive via
/// the sync engine's real-time listeners into the same local store this
/// contract reads — the domain never distinguishes transport.
abstract interface class GoalCommentRepository {
  /// Live comment thread for one goal, oldest first.
  Stream<List<GoalComment>> watchComments(String goalId);

  /// Adds a comment; echoes the persisted entity. Authorship rules are
  /// enforced server-side (Database Architecture §2.6, invariant 3) —
  /// this contract records what the authenticated user writes.
  FutureResult<GoalComment> add(GoalComment comment);

  /// Edits a comment's body; echoes the persisted entity. The edit
  /// window (PRD: 24h) is a use-case policy, not a storage rule.
  FutureResult<GoalComment> update(GoalComment comment);

  /// Soft-deletes a comment (tombstone at [deletedAt]).
  FutureResult<void> softDelete(
    String commentId, {
    required DateTime deletedAt,
  });
}
