/// Enumerations owned by the goals domain. Hive typeIds:
/// `HiveTypeIds.goalCategory` / `.goalPriority` / `.goalVisibility`.
///
/// Enum law (Database Architecture §2.10): values are append-only and never
/// reordered — persisted adapters depend on positional stability.
library;

/// The life dimension a goal belongs to (PRD FR-3.1). Categories are the
/// KPI engine's grouping axis, so this set mirrors the PRD's category
/// scores exactly.
enum GoalCategory {
  /// Worship & spiritual practice.
  worship,

  /// Learning & skill development.
  learning,

  /// Health & fitness.
  health,

  /// Career & professional growth.
  career,

  /// Relationships — partner, family, community.
  relationships,

  /// Personal growth & character.
  personalGrowth,

  /// Productivity & execution.
  productivity,
}

/// User-assigned importance (PRD FR-3.1); drives dashboard ordering.
enum GoalPriority {
  /// Highest urgency; surfaces first.
  high,

  /// Default importance.
  medium,

  /// Lowest urgency.
  low,
}
