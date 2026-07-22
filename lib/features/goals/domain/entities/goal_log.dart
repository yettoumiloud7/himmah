import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'goal_log.freezed.dart';

/// One completion event for a goal on one local calendar day
/// (Database Architecture §2.4 `goal_logs`; Hive typeId
/// `HiveTypeIds.goalLog`).
///
/// Logs are the **facts** the KPI engine, streaks, and history read; a
/// missed day is the *absence* of a log (see [CompletionStatus]). The
/// status↔percentage relationship is enforced by invariant so downstream
/// arithmetic never needs defensive re-checking:
/// completed ⇒ 100 · partial ⇒ 1–99 · skipped ⇒ 0.
@freezed
abstract class GoalLog with _$GoalLog {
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
  @Assert(
    'measuredValue == null || measuredValue! >= 0',
    'a measured value cannot be negative',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory GoalLog({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// The goal this fact belongs to.
    required String goalId,

    /// The local calendar day this log is bucketed under
    /// (Database Architecture D6).
    required LocalDate localDate,

    /// The recorded outcome.
    required CompletionStatus status,

    /// Completion percentage, bound to [status] by invariant.
    @Default(100) int completionPct,

    /// Optional reason for a skip (skipped logs only, by invariant).
    String? skipReason,

    /// The measured quantity for this day, when the goal carries a
    /// `GoalMetric` ("ran 5 km"). The per-day **fact**; the metric's
    /// `currentValue` is the aggregate **state** use cases maintain
    /// from these facts. Unit/type live on the goal's metric.
    double? measuredValue,

    /// The instant the user logged it (UTC) — orders multiple events
    /// within a day; [localDate] remains the bucketing key.
    required DateTime loggedAt,
  }) = _GoalLog;
}
