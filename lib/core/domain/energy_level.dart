/// The energy a goal or habit *demands* (Hive typeId:
/// `HiveTypeIds.energyLevel`).
///
/// Deliberately distinct from `DailyCheckIn.energy` (1–5), which records
/// the energy the user *has*: demand is planning metadata on the task;
/// state is a daily fact about the person. Matching the two — "you have
/// low energy today; here are your low-energy goals" — is a future
/// AI-scheduling hook, which is why both exist from day one.
enum EnergyLevel {
  /// Doable while tired (dhikr, light reading).
  low,

  /// Normal focus required.
  medium,

  /// Peak-focus work (deep study, hard training).
  high,
}
