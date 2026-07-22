import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

part 'goal_template.freezed.dart';

/// A reusable goal blueprint (PRD FR-15.2; Database Architecture rev 1.2
/// `goal_templates`; Hive typeId: `HiveTypeIds.goalTemplate`).
///
/// A **user-data aggregate** (it syncs): users save their own recurring
/// setups ("Ramadan reading plan") as templates. *Built-in* suggested
/// templates are content, not user data — the content layer produces Goal
/// drafts directly and never stores rows here.
///
/// [instantiate] is a pure domain function: identity, clock, and start
/// date are **passed in** (use cases own id generation and time, per
/// DDD purity), and per-goal state — progress, sharing, dependencies,
/// lifecycle — deliberately starts fresh: a template is configuration,
/// never a snapshot of a live goal.
@freezed
abstract class GoalTemplate with _$GoalTemplate {
  @Assert('name.trim().isNotEmpty', 'a template needs a name')
  @Assert(
    'estimatedDuration == null || estimatedDuration!.inSeconds > 0',
    'an estimated duration must be positive when present',
  )
  @Assert(
    'searchKeywords.every((k) => k.trim().isNotEmpty)',
    'search keywords cannot be blank',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory GoalTemplate({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// Template display name (becomes the goal's title on instantiation).
    required String name,

    /// Default description.
    @Default('') String description,

    /// Default KPI dimension.
    required GoalCategory category,

    /// Default priority.
    @Default(GoalPriority.medium) GoalPriority priority,

    /// Default schedule pattern.
    required Recurrence recurrence,

    /// Default difficulty; null = unspecified.
    Difficulty? difficulty,

    /// Default demanded energy; null = unspecified.
    EnergyLevel? energyLevel,

    /// Default estimated effort per occurrence.
    Duration? estimatedDuration,

    /// Blueprint metric (type/target/unit). Instantiation always
    /// resets progress to zero — configuration, never a snapshot.
    GoalMetric? metric,

    /// Blueprint milestones. Instantiation supplies fresh copies with new
    /// ids — these embedded ids are placeholders within the blueprint.
    @Default(<Milestone>[]) List<Milestone> defaultMilestones,

    /// Default tag references.
    @Default(<String>[]) List<String> tagIds,

    /// Extra search terms/synonyms.
    @Default(<String>[]) List<String> searchKeywords,

    /// Schemaless, AI-ready extension point (JSON-encodable by contract).
    @Default(<String, Object?>{}) Map<String, Object?> metadata,

    /// Optional brand-token color (hex).
    String? colorHex,

    /// Optional icon token name.
    String? icon,
  }) = _GoalTemplate;

  const GoalTemplate._();

  /// Materializes a fresh [Goal] from this blueprint.
  ///
  /// The caller (a use case) supplies the new identity ([goalId], fresh
  /// [meta]) and the [startDate]; [milestones] should be re-id'd copies of
  /// [defaultMilestones] (id generation belongs to the use case). Progress,
  /// sharing, dependencies, and lifecycle start at their pristine defaults.
  Goal instantiate({
    required String goalId,
    required SyncMeta meta,
    required LocalDate startDate,
    List<Milestone> milestones = const [],
  }) =>
      Goal(
        id: goalId,
        meta: meta,
        title: name,
        description: description,
        category: category,
        priority: priority,
        recurrence: recurrence,
        startDate: startDate,
        milestones: milestones,
        tagIds: tagIds,
        colorHex: colorHex,
        icon: icon,
        difficulty: difficulty,
        energyLevel: energyLevel,
        estimatedDuration: estimatedDuration,
        metric: metric?.copyWith(currentValue: 0),
        searchKeywords: searchKeywords,
        metadata: metadata,
      );
}
