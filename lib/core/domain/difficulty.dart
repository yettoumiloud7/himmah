/// How demanding a goal or habit is (Hive typeId:
/// `HiveTypeIds.difficulty`).
///
/// Lives in `core/domain` — goals and habits both carry it and neither may
/// import the other (System Architecture §2.4 DAG). Nullable at use sites:
/// difficulty is invited, never demanded (calm-interaction principle).
/// Future hooks: XP weighting (gamification) and AI workload balancing.
enum Difficulty {
  /// Light lift; minutes of easy effort.
  easy,

  /// A normal, deliberate effort.
  moderate,

  /// A serious commitment; plan around it.
  hard,
}
