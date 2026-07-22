import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'milestone.freezed.dart';

/// A sub-goal embedded in a [Goal]'s `milestones` list (PRD FR-3.1;
/// Hive typeId: `HiveTypeIds.milestone`).
///
/// This **is** the *GoalMilestone* concept — named `Milestone` because it
/// lives inside the goals bounded context, where the prefix is noise.
///
/// Embedded rather than a standalone entity: milestones have no life of
/// their own (no independent sync, sharing, or logs) — they are ordered
/// checklist items whose order is their list position.
@freezed
abstract class Milestone with _$Milestone {
  @Assert('title.trim().isNotEmpty', 'a milestone needs a title')
  @Assert(
    'completedAt == null || isDone',
    'a completion instant implies the milestone is done',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Milestone({
    /// Stable identifier within the goal (UUIDv7) — survives reordering.
    required String id,

    /// What this milestone represents.
    required String title,

    /// Whether it has been achieved.
    @Default(false) bool isDone,

    /// Optional target date for this milestone.
    LocalDate? targetDate,

    /// Optional note or acceptance criteria.
    @Default('') String note,

    /// When it was achieved (UTC); non-null implies [isDone].
    DateTime? completedAt,
  }) = _Milestone;
}
