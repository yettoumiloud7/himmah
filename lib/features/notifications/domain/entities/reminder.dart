import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'reminder.freezed.dart';

/// What a [Reminder] is about (Hive typeId: `HiveTypeIds.reminderType`).
enum ReminderType {
  /// Prayer-time reminder (scheduled from computed prayer times).
  prayer,

  /// A specific goal ([Reminder.targetId] = goal id).
  goal,

  /// A specific habit ([Reminder.targetId] = habit id).
  habit,

  /// Quran reading/review session.
  quran,

  /// Health nudges (water, sleep, exercise).
  health,

  /// User-defined.
  custom,
}

/// A reminder configuration (PRD FR-12; Database Architecture §2.4
/// `reminders`; Hive typeId: `HiveTypeIds.reminder`).
///
/// This is the **synced source of truth** for multi-device reminder setup;
/// the notifications engine compiles it into OS-level local notifications
/// per device (System Architecture §2.8 — deterministic reminders are
/// scheduled on-device and fire fully offline).
///
/// Time is [minutesOfDay] (0–1439) rather than Flutter's `TimeOfDay`: the
/// domain stays pure Dart (ADR-006), and an integer syncs and compares
/// trivially.
@freezed
abstract class Reminder with _$Reminder {
  @Assert(
    'minutesOfDay >= 0 && minutesOfDay <= 1439',
    'minutesOfDay is within a single day (0–1439)',
  )
  @Assert(
    'weekdays.every((d) => d >= 1 && d <= 7)',
    'weekdays use DateTime.monday (1) … DateTime.sunday (7)',
  )
  @Assert(
    'type == ReminderType.goal || type == ReminderType.habit '
        '|| targetId == null',
    'targetId only accompanies goal/habit reminders',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Reminder({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// What this reminder is about.
    required ReminderType type,

    /// The goal/habit id for targeted types; `null` otherwise (invariant).
    String? targetId,

    /// Local wall-clock firing time as minutes from midnight (0–1439).
    /// Prayer reminders ignore this and follow computed prayer times.
    required int minutesOfDay,

    /// ISO weekdays it fires on; **empty means every day**.
    @Default(<int>{}) Set<int> weekdays,

    /// Master switch.
    @Default(true) bool enabled,

    /// User-facing label (e.g. "Evening review").
    @Default('') String label,
  }) = _Reminder;

  const Reminder._();

  /// Wall-clock hour, 0–23.
  int get hour => minutesOfDay ~/ 60;

  /// Wall-clock minute, 0–59.
  int get minute => minutesOfDay % 60;

  /// Whether this reminder fires on ISO [weekday] (1–7).
  bool firesOn(int weekday) =>
      weekdays.isEmpty || weekdays.contains(weekday);
}
