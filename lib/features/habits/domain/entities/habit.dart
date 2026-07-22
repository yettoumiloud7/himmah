import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/features/habits/domain/entities/habit_frequency.dart';

part 'habit.freezed.dart';

/// A habit — a recurring practice tracked by *frequency + quota*
/// (PRD FR-4; Database Architecture §2.4 `habits`; Hive typeId
/// `HiveTypeIds.habit`).
///
/// Optionally linked to a goal ([goalId]) per the PRD's "every goal can
/// become a habit" — the link is a reference, not ownership: habits sync,
/// archive, and log independently. Day-level facts live in `HabitLog`;
/// streaks and completion rates are derived at read time.
@freezed
abstract class Habit with _$Habit {
  @Assert('title.trim().isNotEmpty', 'a habit needs a title')
  @Assert('targetPerPeriod >= 1', 'the quota must be at least 1 per period')
  @Assert(
    'preferredWeekdays.every((d) => d >= 1 && d <= 7)',
    'preferredWeekdays use DateTime.monday (1) … DateTime.sunday (7)',
  )
  @Assert(
    'shareScope == ShareScope.shared || sharedWith.isEmpty',
    'a private habit cannot have sharedWith entries (high-stakes invariant)',
  )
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
  factory Habit({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// The habit's name. Non-empty by invariant.
    required String title,

    /// Optional description / completion criteria.
    @Default('') String description,

    /// Optional linked goal (PRD FR-4.1 "Related Goal"). Reference only;
    /// integrity is app-enforced (Database Architecture §2.4).
    String? goalId,

    /// The quota period.
    required HabitFrequency frequency,

    /// Times per [frequency] period that count as fully on-track
    /// (e.g. weekly + 3 = "3× per week").
    @Default(1) int targetPerPeriod,

    /// Informational preferred days (ISO weekday numbers) — drives
    /// reminder scheduling and calendar hints, never correctness.
    @Default(<int>{}) Set<int> preferredWeekdays,

    /// Active vs archived. Soft-deletion lives on [meta].
    @Default(Lifecycle.active) Lifecycle lifecycle,

    /// Who may see this habit — Shared Habits are a *state* of Habit,
    /// not a separate entity (mirrors Goal). Domain-ready now; sync
    /// rules/indexes activate when the Shared Habits feature ships
    /// (additive per Database Architecture §2.5–§2.6). High-stakes.
    @Default(ShareScope.private) ShareScope shareScope,

    /// Partner uids granted read access; empty unless shared. High-stakes.
    @Default(<String>[]) List<String> sharedWith,

    /// Freeform tag references (`Tag` ids) — organizational metadata.
    @Default(<String>[]) List<String> tagIds,

    /// Optional brand-token color (hex); theme default when null.
    String? colorHex,

    /// Optional icon token name from the design system.
    String? icon,

    /// How demanding this habit is; null = unspecified.
    Difficulty? difficulty,

    /// The focus energy it demands; null = unspecified.
    EnergyLevel? energyLevel,

    /// Estimated effort per completion; positive when present.
    Duration? estimatedDuration,

    /// Extra search terms/synonyms (PRD FR-15.1; AI matching hook).
    @Default(<String>[]) List<String> searchKeywords,

    /// Schemaless, AI-ready extension point (JSON-encodable by
    /// data-layer contract; never authoritative for domain logic).
    @Default(<String, Object?>{}) Map<String, Object?> metadata,
  }) = _Habit;

  const Habit._();

  /// Whether this habit is actually visible to a partner right now.
  bool get isShared =>
      shareScope == ShareScope.shared && sharedWith.isNotEmpty;
}
