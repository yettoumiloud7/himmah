import 'package:freezed_annotation/freezed_annotation.dart';

part 'badge.freezed.dart';

/// A badge **definition** — a catalog item, not an unlock (that is
/// `Achievement`). Hive typeId: `HiveTypeIds.badge`.
///
/// Identity is [code] (e.g. `fajr_champion`, `consistency_hero` — PRD
/// Gamification Strategy), a stable string so the catalog can move from
/// code-defined constants to a remote/content-driven source later without
/// invalidating unlock records. No [SyncMeta]: definitions are content,
/// not user data — they version with the catalog, not the sync engine.
@freezed
abstract class Badge with _$Badge {
  @Assert('code.trim().isNotEmpty', 'a badge needs a stable code')
  @Assert('name.trim().isNotEmpty', 'a badge needs a display name')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Badge({
    /// Stable catalog identity (never renamed once shipped).
    required String code,

    /// Display name (localization key upstream).
    required String name,

    /// What earns it.
    required String description,

    /// Icon token name from the design system.
    required String icon,

    /// Prestige tier.
    @Default(BadgeTier.bronze) BadgeTier tier,
  }) = _Badge;
}

/// Prestige tiers for badges.
enum BadgeTier {
  /// Entry milestones (e.g. 7-day streaks).
  bronze,

  /// Sustained consistency (e.g. 30-day streaks).
  silver,

  /// Long-horizon mastery (e.g. 100/365-day streaks).
  gold,
}
