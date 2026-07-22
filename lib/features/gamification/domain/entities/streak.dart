import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'streak.freezed.dart';

/// What a [Streak] counts consecutive days of
/// (Hive typeId reserved within the gamification range via [Streak]).
enum StreakSubjectType {
  /// A specific goal ([Streak.subjectId] = goal id).
  goal,

  /// A specific habit ([Streak.subjectId] = habit id).
  habit,

  /// All five daily prayers completed.
  prayer,

  /// Any tracked activity at all — the dashboard's headline streak.
  overall,
}

/// Consecutive-day streak state for one subject (PRD FR-9.4; Database
/// Architecture §2.4 `state/`; Hive typeId: `HiveTypeIds.streak`).
///
/// **Natural-key aggregate:** identity is the subject ([subjectType] +
/// [subjectId]), exposed as [key] for storage. This is a persisted running
/// state — recomputable from logs, but maintained incrementally so the
/// dashboard reads it in O(1) (System Architecture §4 Decision 1).
///
/// The day arithmetic lives here, in the pure domain, because streak
/// correctness across month/year boundaries and idempotent re-logging is
/// exactly the kind of logic that must be tested once, centrally.
@freezed
abstract class Streak with _$Streak {
  @Assert('current >= 0 && longest >= 0', 'streak counts are non-negative')
  @Assert('longest >= current', 'the record can never trail the current run')
  const factory Streak({
    /// What this streak counts.
    required StreakSubjectType subjectType,

    /// The specific goal/habit id, or `null` for prayer/overall subjects.
    String? subjectId,

    /// Length of the current consecutive-day run.
    @Default(0) int current,

    /// The longest run ever achieved.
    @Default(0) int longest,

    /// The last local day counted; `null` before the first completion.
    LocalDate? lastDate,
  }) = _Streak;

  const Streak._();

  /// A fresh zero streak for [subjectType]/[subjectId].
  factory Streak.initial(
    StreakSubjectType subjectType, {
    String? subjectId,
  }) =>
      Streak(subjectType: subjectType, subjectId: subjectId);

  /// Storage key: `"{type}:{id}"` (`"overall:"` for subject-less types).
  String get key => '${subjectType.name}:${subjectId ?? ''}';

  /// This streak advanced by a completion on [day].
  ///
  /// Idempotent for the same day; a completion the day after [lastDate]
  /// extends the run; a gap restarts at 1; an out-of-order past day is
  /// ignored (logs remain the source of truth for history — a backfill
  /// recompute handles retroactive edits).
  Streak record(LocalDate day) {
    final last = lastDate;
    if (last != null && !day.isAfter(last)) {
      return this; // same day (idempotent) or out-of-order past day
    }
    final extended = last != null && day.differenceInDays(last) == 1;
    final next = extended ? current + 1 : 1;
    return copyWith(
      current: next,
      longest: next > longest ? next : longest,
      lastDate: day,
    );
  }

  /// Whether the run is broken as of [today] (no completion yesterday or
  /// today). The UI uses this for the gentle "streak at risk" state —
  /// never punitive language (PRD motivation principles).
  bool isBrokenAsOf(LocalDate today) {
    final last = lastDate;
    return last != null && today.differenceInDays(last) > 1;
  }
}
