import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/journal/domain/entities/mood.dart';

part 'daily_check_in.freezed.dart';

/// A lightweight daily pulse — mood, energy, one line — distinct from the
/// full [JournalEntry]: the check-in is a ten-second touchpoint (dashboard
/// prompt, muhasaba nudge); the journal is deliberate reflection. Keeping
/// them separate lets the dashboard invite a check-in without implying the
/// weight of journaling (calm-interaction design principle).
///
/// **Natural-key aggregate:** identity is [localDate] (one per day);
/// storage key is `localDate.isoString`. Database Architecture rev 1.1
/// adds the `daily_checkins` collection/box additively.
/// Hive typeId: `HiveTypeIds.dailyCheckIn`.
@freezed
abstract class DailyCheckIn with _$DailyCheckIn {
  @Assert(
    'energy == null || (energy! >= 1 && energy! <= 5)',
    'energy is a 1–5 scale when present',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory DailyCheckIn({
    /// Sync envelope.
    required SyncMeta meta,

    /// Identity: the local calendar day.
    required LocalDate localDate,

    /// Optional mood on the shared five-point scale.
    Mood? mood,

    /// Optional energy level, 1–5.
    int? energy,

    /// One-line note or intention.
    @Default('') String note,
  }) = _DailyCheckIn;
}
