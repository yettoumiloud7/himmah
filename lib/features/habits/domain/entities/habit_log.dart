import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'habit_log.freezed.dart';

/// One completion event for a habit on one local calendar day
/// (Database Architecture §2.4 `habit_logs`; Hive typeId
/// `HiveTypeIds.habitLog`).
///
/// Same fact discipline as `GoalLog`: a miss is the absence of a log; the
/// status↔percentage relationship is invariant-enforced so streak and
/// quota arithmetic never re-validates.
@freezed
abstract class HabitLog with _$HabitLog {
  @Assert(
    'status != CompletionStatus.completed || completionPct == 100',
    'a completed log is 100% by definition',
  )
  @Assert(
    'status != CompletionStatus.partial '
        '|| (completionPct >= 1 && completionPct <= 99)',
    'a partial log is 1–99%',
  )
  @Assert(
    'status != CompletionStatus.skipped || completionPct == 0',
    'a skipped log is 0%',
  )
  @Assert(
    'skipReason == null || status == CompletionStatus.skipped',
    'skipReason only accompanies a skipped log',
  )
  const factory HabitLog({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// The habit this fact belongs to.
    required String habitId,

    /// The local calendar day this log is bucketed under
    /// (Database Architecture D6).
    required LocalDate localDate,

    /// The recorded outcome.
    required CompletionStatus status,

    /// Completion percentage, bound to [status] by invariant.
    @Default(100) int completionPct,

    /// Optional reason for a skip (skipped logs only, by invariant).
    String? skipReason,

    /// The instant the user logged it (UTC); [localDate] is the bucket.
    required DateTime loggedAt,
  }) = _HabitLog;
}
