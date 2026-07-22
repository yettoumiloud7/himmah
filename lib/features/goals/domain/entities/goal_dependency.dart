import 'package:freezed_annotation/freezed_annotation.dart';

part 'goal_dependency.freezed.dart';

/// A directional dependency embedded in a goal's `dependencies` list
/// (Hive typeId: `HiveTypeIds.goalDependency`): *this goal is unlocked by
/// the prerequisite goal*.
///
/// Distinct from `Goal.relatedGoalIds` (loose, symmetric association):
/// a dependency is directional planning structure — dashboards can dim
/// blocked goals, and future AI sequencing reads it. Cross-aggregate
/// integrity (the prerequisite exists, no cycles across goals) is
/// use-case-enforced; the entity enforces what it can see locally
/// (no self-dependency, via the owning Goal's invariant).
@freezed
abstract class GoalDependency with _$GoalDependency {
  @Assert(
    'prerequisiteGoalId.trim().isNotEmpty',
    'a dependency references a prerequisite goal',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory GoalDependency({
    /// The goal that must be completed first.
    required String prerequisiteGoalId,

    /// Optional human note ("finish the basics course first").
    @Default('') String note,
  }) = _GoalDependency;
}
