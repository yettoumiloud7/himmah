import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'goal_comment.freezed.dart';

/// A comment on a goal — the user's own reflection or a partner's
/// encouragement (PRD FR-13; System Architecture §2.9). Lives in the
/// goal's `comments` subcollection; Hive typeId `HiveTypeIds.goalComment`.
///
/// Authorship is identity, not role: [authorUid] distinguishes "mine" from
/// "my partner's" at render time, and security rules bind create/edit
/// rights to it server-side (Database Architecture §2.6, invariant 3).
@freezed
abstract class GoalComment with _$GoalComment {
  @Assert('body.trim().isNotEmpty', 'a comment needs a body')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory GoalComment({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope; [SyncMeta.createdAt] is the comment's timestamp.
    required SyncMeta meta,

    /// The goal this comment belongs to.
    required String goalId,

    /// Who wrote it — the owner or a partner in the goal's `sharedWith`.
    required String authorUid,

    /// The comment text. Non-empty by invariant.
    required String body,
  }) = _GoalComment;
}
