import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'recurrence.freezed.dart';

/// A goal's schedule pattern (PRD FR-3.1; Hive typeId:
/// `HiveTypeIds.recurrence`), modeled as a sealed union so impossible
/// combinations are unrepresentable and matching is compiler-exhaustive.
///
/// The behavioral heart is [occursOn]: given the goal's [start] anchor date,
/// is the goal scheduled on `date`? Dashboards ("today's goals"), streaks,
/// and derived miss-detection all delegate here — which is why this logic
/// lives in the pure domain and is tested against the calendar's sharp
/// edges (short months, leap years) rather than scattered across features.
@freezed
sealed class Recurrence with _$Recurrence {
  const Recurrence._();

  /// Occurs exactly once, on the goal's start date.
  const factory Recurrence.oneTime() = OneTimeRecurrence;

  /// Occurs every day from the start date onward.
  const factory Recurrence.daily() = DailyRecurrence;

  /// Occurs on the given ISO [weekdays] ([DateTime.monday]=1 …
  /// [DateTime.sunday]=7) from the start date onward — e.g. Monday +
  /// Thursday fasting is `{1, 4}`.
  @Assert('weekdays.isNotEmpty', 'a weekly recurrence needs at least one day')
  @Assert(
    'weekdays.every((d) => d >= 1 && d <= 7)',
    'weekdays must use DateTime.monday (1) … DateTime.sunday (7)',
  )
  // Non-const (unlike its siblings): the weekday invariants call
  // .isNotEmpty/.every — runtime checks, not potentially-constant
  // expressions (Stack Lock rev 1.7).
  factory Recurrence.weekly({required Set<int> weekdays}) =
      WeeklyRecurrence;

  /// Occurs on [dayOfMonth] each month. In months shorter than
  /// [dayOfMonth], it **clamps to the month's last day** (the 31st becomes
  /// Feb 28/29) rather than silently skipping the month.
  @Assert(
    'dayOfMonth >= 1 && dayOfMonth <= 31',
    'dayOfMonth must be within 1–31',
  )
  const factory Recurrence.monthly({required int dayOfMonth}) =
      MonthlyRecurrence;

  /// Occurs every third month from the start date, on the start date's
  /// day-of-month (clamped for shorter months).
  const factory Recurrence.quarterly() = QuarterlyRecurrence;

  /// Occurs annually on the start date's month and day; a Feb-29 anchor
  /// clamps to Feb 28 in non-leap years.
  const factory Recurrence.yearly() = YearlyRecurrence;

  /// Whether this pattern schedules an occurrence on [date], anchored at
  /// the goal's [start] date. Always `false` before [start].
  bool occursOn(LocalDate date, {required LocalDate start}) {
    if (date.isBefore(start)) {
      return false;
    }
    switch (this) {
      case OneTimeRecurrence():
        return date == start;
      case DailyRecurrence():
        return true;
      case WeeklyRecurrence(:final weekdays):
        return weekdays.contains(date.weekday);
      case MonthlyRecurrence(:final dayOfMonth):
        return date.day == _clampDay(dayOfMonth, date);
      case QuarterlyRecurrence():
        final monthsSinceStart =
            (date.year - start.year) * 12 + (date.month - start.month);
        return monthsSinceStart % 3 == 0 &&
            date.day == _clampDay(start.day, date);
      case YearlyRecurrence():
        return date.month == start.month &&
            date.day == _clampDay(start.day, date);
    }
  }

  /// [preferredDay] clamped into the month of [date] — the 31st in April
  /// resolves to the 30th; a Feb-29 anchor resolves to the 28th in
  /// non-leap years.
  static int _clampDay(int preferredDay, LocalDate date) =>
      preferredDay > date.daysInMonth ? date.daysInMonth : preferredDay;
}
