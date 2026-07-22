import 'package:equatable/equatable.dart';

/// A calendar date with no time or timezone component.
///
/// Implements Database Architecture §2.2 / Design Decision 6: day-bucketed
/// facts ("did I pray Fajr *today*", journal entries, KPI records) are keyed
/// by the **local calendar day**, formatted `yyyy-MM-dd`. [DateTime] is an
/// instant, not a date — using it for day semantics shifts a Maghrib prayer
/// into "tomorrow" across timezones. This type makes the distinction
/// unrepresentable rather than a convention.
///
/// Values are validated at construction ([ArgumentError] on impossible
/// dates, leap years respected). Arithmetic is performed through UTC
/// [DateTime] internally, making it immune to DST transitions.
final class LocalDate extends Equatable implements Comparable<LocalDate> {
  /// Creates a validated calendar date.
  ///
  /// Throws [ArgumentError] if [month] is outside 1–12 or [day] is outside
  /// the valid range for that month and year.
  factory LocalDate(int year, int month, int day) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be within 1–12');
    }
    final maxDay = daysInMonthOf(year, month);
    if (day < 1 || day > maxDay) {
      throw ArgumentError.value(
        day,
        'day',
        'must be within 1–$maxDay for $year-$month',
      );
    }
    return LocalDate._(year, month, day);
  }

  const LocalDate._(this.year, this.month, this.day);

  /// The calendar date of [dateTime] **in its own zone** (local components
  /// of a local [DateTime]; UTC components of a UTC one).
  factory LocalDate.fromDateTime(DateTime dateTime) =>
      LocalDate(dateTime.year, dateTime.month, dateTime.day);

  /// Today in the device's current local timezone.
  ///
  /// **Domain logic must not call this** — inject `DomainClock` and use
  /// `clock.today()` instead (testability rule). Retained as a
  /// presentation-layer convenience.
  factory LocalDate.today() => LocalDate.fromDateTime(DateTime.now());

  /// Parses a strict `yyyy-MM-dd` string.
  ///
  /// Throws [FormatException] on malformed input or impossible dates.
  factory LocalDate.parse(String input) {
    final match = _isoPattern.firstMatch(input);
    if (match == null) {
      throw FormatException('expected yyyy-MM-dd', input);
    }
    try {
      return LocalDate(
        int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3]!),
      );
    } on ArgumentError catch (error) {
      throw FormatException('invalid date: ${error.message}', input);
    }
  }

  /// [parse] returning `null` instead of throwing.
  static LocalDate? tryParse(String input) {
    try {
      return LocalDate.parse(input);
    } on FormatException {
      return null;
    }
  }

  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Calendar year.
  final int year;

  /// Calendar month, 1–12.
  final int month;

  /// Calendar day of month, 1–31.
  final int day;

  /// Whether [year] is a Gregorian leap year.
  static bool isLeapYear(int year) =>
      year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

  /// Number of days in [month] of [year].
  static int daysInMonthOf(int year, int month) {
    const lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == DateTime.february && isLeapYear(year)) {
      return 29;
    }
    return lengths[month - 1];
  }

  /// Number of days in this date's month.
  int get daysInMonth => daysInMonthOf(year, month);

  /// Day of week, [DateTime.monday] (1) … [DateTime.sunday] (7).
  int get weekday => toUtcDateTime().weekday;

  /// This date at midnight UTC — the canonical instant for arithmetic.
  DateTime toUtcDateTime() => DateTime.utc(year, month, day);

  /// This date shifted by [days] (negative to go back). DST-immune.
  LocalDate addDays(int days) =>
      LocalDate.fromDateTime(toUtcDateTime().add(Duration(days: days)));

  /// Whole days from [other] to `this` (positive when `this` is later).
  int differenceInDays(LocalDate other) =>
      toUtcDateTime().difference(other.toUtcDateTime()).inDays;

  /// Whether `this` is strictly before [other].
  bool isBefore(LocalDate other) => compareTo(other) < 0;

  /// Whether `this` is strictly after [other].
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  /// The `yyyy-MM-dd` form — the storage key format
  /// (Database Architecture §2.4).
  String get isoString =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(LocalDate other) =>
      (year * 10000 + month * 100 + day) -
      (other.year * 10000 + other.month * 100 + other.day);

  @override
  List<Object?> get props => [year, month, day];

  @override
  String toString() => isoString;
}
