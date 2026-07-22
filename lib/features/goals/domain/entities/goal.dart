import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_dependency.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

part 'goal.freezed.dart';

/// A goal — the aggregate root of the goals feature and the unified model
/// for **all** categories, including learning (Database Architecture §2.4,
/// Design Decision D3: one `goals` collection, category-discriminated).
///
/// Stores durable intent and configuration only. Day-level facts live in
/// `GoalLog` entries; day-level states the PRD names ("Completed Today",
/// "Missed", "Overdue") are derived at read time from logs + [recurrence]
/// — never stored here.
///
/// Firestore: `users/{uid}/goals/{id}` · Hive: `HiveBoxNames.goals(uid)`,
/// typeId `HiveTypeIds.goal`.
@freezed
abstract class Goal with _$Goal {
  @Assert('title.trim().isNotEmpty', 'a goal needs a title')
  @Assert(
    'progressPct >= 0 && progressPct <= 100',
    'progressPct is a percentage (0–100)',
  )
  @Assert(
    'deadline == null || !deadline!.isBefore(startDate)',
    'a deadline cannot precede the start date',
  )
  @Assert(
    'shareScope == ShareScope.shared || sharedWith.isEmpty',
    'a private goal cannot have sharedWith entries (high-stakes invariant)',
  )
  @Assert(
    'estimatedDuration == null || estimatedDuration!.inSeconds > 0',
    'an estimated duration must be positive when present',
  )
  @Assert(
    'searchKeywords.every((k) => k.trim().isNotEmpty)',
    'search keywords cannot be blank',
  )
  @Assert(
    'dependencies.every((d) => d.prerequisiteGoalId != id)',
    'a goal cannot depend on itself',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Goal({
    /// UUIDv7 identity (Database Architecture §2.2).
    required String id,

    /// Sync envelope — creation/edit instants, tombstone, sync indicator.
    required SyncMeta meta,

    /// The goal's name. Non-empty by invariant.
    required String title,

    /// Optional longer description / notes / context.
    @Default('') String description,

    /// Life dimension — the KPI engine's grouping axis.
    required GoalCategory category,

    /// User-assigned importance; drives dashboard ordering.
    @Default(GoalPriority.medium) GoalPriority priority,

    /// Active vs archived. Soft-deletion lives on [meta], not here.
    @Default(Lifecycle.active) Lifecycle lifecycle,

    /// Schedule pattern; [isDueOn] delegates to it anchored at [startDate].
    required Recurrence recurrence,

    /// Anchor date for the schedule (local calendar day).
    required LocalDate startDate,

    /// Optional target date; never before [startDate] by invariant.
    LocalDate? deadline,

    /// Long-horizon progress (0–100) for cumulative goals (e.g. a course
    /// 60% complete). Maintained by use cases; distinct from per-day
    /// completion, which lives in logs.
    @Default(0) int progressPct,

    /// Who may see this goal. **High-stakes sync field** — concurrent
    /// changes prompt, never silently merge (Database Architecture §2.9.3).
    @Default(ShareScope.private) ShareScope shareScope,

    /// Partner uids granted read access (System Architecture §2.9).
    /// Empty unless [shareScope] is shared, by invariant. High-stakes.
    @Default(<String>[]) List<String> sharedWith,

    /// Cross-references to related goals (PRD FR-3.1). Referential
    /// integrity is app-enforced (Database Architecture §2.4).
    @Default(<String>[]) List<String> relatedGoalIds,

    /// Ordered sub-goals (PRD FR-3.1); order is list position.
    @Default(<Milestone>[]) List<Milestone> milestones,

    /// Freeform tag references (`Tag` ids) — organizational metadata.
    @Default(<String>[]) List<String> tagIds,

    /// Optional brand-token color (hex, e.g. `#C7A55A`); presentation
    /// resolves theme defaults when null.
    String? colorHex,

    /// Optional icon token name from the design system.
    String? icon,

    /// How demanding this goal is; null = unspecified (never forced).
    Difficulty? difficulty,

    /// The focus energy it demands; null = unspecified.
    EnergyLevel? energyLevel,

    /// Estimated effort per occurrence; positive when present.
    Duration? estimatedDuration,

    /// Extra search terms/synonyms (PRD FR-15.1; AI matching hook).
    @Default(<String>[]) List<String> searchKeywords,

    /// Directional prerequisites — this goal is unlocked by these.
    /// Never self-referential, by invariant.
    @Default(<GoalDependency>[]) List<GoalDependency> dependencies,

    /// Optional measurable progress (null = pure completion goal —
    /// the pre-metrics model, unchanged). Self-validating value object.
    GoalMetric? metric,

    /// Schemaless, AI-ready extension point. Contents must remain
    /// JSON-encodable (data-layer contract) and are **never**
    /// authoritative for domain logic.
    @Default(<String, Object?>{}) Map<String, Object?> metadata,
  }) = _Goal;

  const Goal._();

  /// Whether this goal is actually visible to a partner right now.
  bool get isShared =>
      shareScope == ShareScope.shared && sharedWith.isNotEmpty;

  /// Whether the schedule places this goal on [date]
  /// (delegates to [recurrence] anchored at [startDate]).
  bool isDueOn(LocalDate date) =>
      recurrence.occursOn(date, start: startDate);

  /// Whether this goal has prerequisite goals.
  bool get hasDependencies => dependencies.isNotEmpty;

  /// Whether this goal tracks measurable progress.
  bool get isMeasurable => metric != null;

  /// Completed milestones over total, or `null` when there are none —
  /// callers distinguish "no milestones" from "0% of milestones".
  double? get milestoneProgress => milestones.isEmpty
      ? null
      : milestones.where((m) => m.isDone).length / milestones.length;
}
