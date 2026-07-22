import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/utils/local_date.dart';

void main() {
  group('Construction & validation', () {
    test('accepts valid dates', () {
      final date = LocalDate(2026, 7, 3);

      expect(date.year, 2026);
      expect(date.month, 7);
      expect(date.day, 3);
    });

    test('rejects impossible months and days', () {
      expect(() => LocalDate(2026, 13, 1), throwsArgumentError);
      expect(() => LocalDate(2026, 0, 1), throwsArgumentError);
      expect(() => LocalDate(2026, 2, 30), throwsArgumentError);
      expect(() => LocalDate(2026, 4, 31), throwsArgumentError);
    });

    test('respects leap years', () {
      expect(LocalDate(2024, 2, 29).day, 29);
      expect(() => LocalDate(2025, 2, 29), throwsArgumentError);
      // Century rule: 1900 not leap, 2000 leap.
      expect(() => LocalDate(1900, 2, 29), throwsArgumentError);
      expect(LocalDate(2000, 2, 29).day, 29);
    });
  });

  group('Parsing & formatting', () {
    test('round-trips the yyyy-MM-dd storage key format', () {
      final date = LocalDate.parse('2026-07-03');

      expect(date, LocalDate(2026, 7, 3));
      expect(date.isoString, '2026-07-03');
      expect(date.toString(), '2026-07-03');
    });

    test('pads single-digit components on output', () {
      expect(LocalDate(870, 1, 5).isoString, '0870-01-05');
    });

    test('rejects malformed or non-strict input', () {
      expect(() => LocalDate.parse('2026-7-03'), throwsFormatException);
      expect(() => LocalDate.parse('03/07/2026'), throwsFormatException);
      expect(() => LocalDate.parse('2026-07-03T00:00'), throwsFormatException);
      expect(() => LocalDate.parse('not a date'), throwsFormatException);
    });

    test('rejects well-formed but impossible dates', () {
      expect(() => LocalDate.parse('2026-02-30'), throwsFormatException);
      expect(() => LocalDate.parse('2026-13-01'), throwsFormatException);
    });

    test('tryParse returns null instead of throwing', () {
      expect(LocalDate.tryParse('2026-02-30'), isNull);
      expect(LocalDate.tryParse('garbage'), isNull);
      expect(LocalDate.tryParse('2026-07-03'), LocalDate(2026, 7, 3));
    });
  });

  group('Calendar knowledge', () {
    test('daysInMonth follows the calendar including leap February', () {
      expect(LocalDate(2026, 1, 1).daysInMonth, 31);
      expect(LocalDate(2026, 4, 1).daysInMonth, 30);
      expect(LocalDate(2026, 2, 1).daysInMonth, 28);
      expect(LocalDate(2024, 2, 1).daysInMonth, 29);
    });

    test('weekday matches the ISO convention', () {
      // July 3, 2026 is a Friday.
      expect(LocalDate(2026, 7, 3).weekday, DateTime.friday);
      expect(LocalDate(2026, 7, 6).weekday, DateTime.monday);
    });
  });

  group('Arithmetic', () {
    test('addDays crosses month and year boundaries', () {
      expect(LocalDate(2026, 1, 31).addDays(1), LocalDate(2026, 2, 1));
      expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2026, 3, 1).addDays(-1), LocalDate(2026, 2, 28));
      expect(LocalDate(2024, 3, 1).addDays(-1), LocalDate(2024, 2, 29));
    });

    test('differenceInDays is signed and leap-aware', () {
      expect(
        LocalDate(2026, 7, 3).differenceInDays(LocalDate(2026, 7, 1)),
        2,
      );
      expect(
        LocalDate(2026, 7, 1).differenceInDays(LocalDate(2026, 7, 3)),
        -2,
      );
      // 2024 is a leap year: Feb 28 -> Mar 1 spans 2 days.
      expect(
        LocalDate(2024, 3, 1).differenceInDays(LocalDate(2024, 2, 28)),
        2,
      );
    });
  });

  group('Ordering & equality', () {
    test('value equality and hashCode agreement', () {
      expect(LocalDate(2026, 7, 3), LocalDate.parse('2026-07-03'));
      expect(
        LocalDate(2026, 7, 3).hashCode,
        LocalDate.parse('2026-07-03').hashCode,
      );
    });

    test('comparison and isBefore/isAfter agree', () {
      final earlier = LocalDate(2026, 7, 3);
      final later = LocalDate(2026, 8, 1);

      expect(earlier.compareTo(later), isNegative);
      expect(earlier.isBefore(later), isTrue);
      expect(later.isAfter(earlier), isTrue);
      expect(earlier.isBefore(earlier), isFalse);
    });

    test('a list of dates sorts chronologically', () {
      final dates = [
        LocalDate(2026, 7, 3),
        LocalDate(2025, 12, 31),
        LocalDate(2026, 1, 1),
      ]..sort();

      expect(dates, [
        LocalDate(2025, 12, 31),
        LocalDate(2026, 1, 1),
        LocalDate(2026, 7, 3),
      ]);
    });
  });

  group('DateTime interop', () {
    test('fromDateTime takes the calendar date in the value\'s own zone',
        () {
      final lateEvening = DateTime(2026, 7, 3, 23, 55);

      expect(LocalDate.fromDateTime(lateEvening), LocalDate(2026, 7, 3));
    });

    test('today matches the current local date', () {
      expect(LocalDate.today(), LocalDate.fromDateTime(DateTime.now()));
    });
  });
}
