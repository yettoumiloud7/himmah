import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'achievement.freezed.dart';

/// An unlocked badge — the user-data record pairing with a `Badge`
/// definition (Database Architecture §2.4 `achievements`; Hive typeId:
/// `HiveTypeIds.achievement`).
///
/// **Natural-key aggregate:** identity is [badgeCode] — a badge unlocks at
/// most once, so the storage key/doc id is the code itself, making unlock
/// writes idempotent by construction.
@freezed
abstract class Achievement with _$Achievement {
  @Assert('badgeCode.trim().isNotEmpty', 'an achievement references a badge')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Achievement({
    /// Sync envelope.
    required SyncMeta meta,

    /// Identity: the unlocked `Badge.code`.
    required String badgeCode,

    /// When it was earned (UTC).
    required DateTime unlockedAt,

    /// Optional provenance — what triggered the unlock (a streak key, a
    /// goal id) for "how I earned this" display.
    String? sourceRef,
  }) = _Achievement;
}
