import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

void main() {
  final start = LocalDate(2026, 1, 15);

  group('Start-date guard (all patterns)', () {
    test('nothing occurs before the anchor date', () {
      final before = start.addDays(-1);
      final patterns = <Recurrence>[
        Recurrence.oneTime(),
        Recurrence.daily(),
        Recurrence.weekly(weekdays: {DateTime.monday}),
        Recurrence.monthly(dayOfMonth: 15),
        Recurrence.quarterly(),
        Recurrence.yearly(),
      ];

      for (final pattern in patterns) {
        expect(pattern.occursOn(before, start: start), isFalse);
      }
    });
  });

  group('oneTime', () {
    test('occurs on the start date only', () {
      const pattern = Recurrence.oneTime();

      expect(pattern.occursOn(start, start: start), isTrue);
      expect(pattern.occursOn(start.addDays(1), start: start), isFalse);
    });
  });

  group('daily', () {
    test('occurs on the start date and every day after', () {
      const pattern = Recurrence.daily();

      expect(pattern.occursOn(start, start: start), isTrue);
      expect(pattern.occursOn(start.addDays(200), start: start), isTrue);
    });
  });

  group('weekly', () {
    test('occurs only on the configured ISO weekdays', () {
      // Monday + Thursday fasting.
      final pattern = Recurrence.weekly(
        weekdays: {DateTime.monday, DateTime.thursday},
      );
      final monday = LocalDate(2026, 1, 19);
      final thursday = LocalDate(2026, 1, 22);
      final friday = LocalDate(2026, 1, 23);

      expect(pattern.occursOn(monday, start: start), isTrue);
      expect(pattern.occursOn(thursday, start: start), isTrue);
      expect(pattern.occursOn(friday, start: start), isFalse);
    });
  });

  group('monthly clamping', () {
    const endOfMonth = Recurrence.monthly(dayOfMonth: 31);

    test('occurs on the configured day in long months', () {
      expect(
        endOfMonth.occursOn(LocalDate(2026, 1, 31), start: start),
        isTrue,
      );
    });

    test('clamps to the last day of shorter months instead of skipping',
        () {
      expect(
        endOfMonth.occursOn(LocalDate(2026, 4, 30), start: start),
        isTrue,
      );
      expect(
        endOfMonth.occursOn(LocalDate(2026, 2, 28), start: start),
        isTrue,
      );
      // Leap February clamps to the 29th, and the 28th is NOT the day.
      expect(
        endOfMonth.occursOn(LocalDate(2028, 2, 29), start: start),
        isTrue,
      );
      expect(
        endOfMonth.occursOn(LocalDate(2028, 2, 28), start: start),
        isFalse,
      );
    });
  });

  group('quarterly', () {
    test('occurs every third month on the anchor day', () {
      const pattern = Recurrence.quarterly();

      expect(
        pattern.occursOn(LocalDate(2026, 4, 15), start: start),
        isTrue,
      );
      expect(
        pattern.occursOn(LocalDate(2026, 7, 15), start: start),
        isTrue,
      );
      expect(
        pattern.occursOn(LocalDate(2026, 3, 15), start: start),
        isFalse,
      );
      expect(
        pattern.occursOn(LocalDate(2026, 4, 16), start: start),
        isFalse,
      );
    });

    test('clamps a month-end anchor in shorter months', () {
      final janThirtyFirst = LocalDate(2026, 1, 31);
      const pattern = Recurrence.quarterly();

      expect(
        pattern.occursOn(LocalDate(2026, 4, 30), start: janThirtyFirst),
        isTrue,
      );
    });
  });

  group('yearly', () {
    test('occurs on the anniversary month and day', () {
      const pattern = Recurrence.yearly();

      expect(
        pattern.occursOn(LocalDate(2027, 1, 15), start: start),
        isTrue,
      );
      expect(
        pattern.occursOn(LocalDate(2027, 1, 16), start: start),
        isFalse,
      );
    });

    test('a Feb-29 anchor clamps to Feb 28 in non-leap years', () {
      final leapAnchor = LocalDate(2024, 2, 29);
      const pattern = Recurrence.yearly();

      expect(
        pattern.occursOn(LocalDate(2025, 2, 28), start: leapAnchor),
        isTrue,
      );
      expect(
        pattern.occursOn(LocalDate(2028, 2, 29), start: leapAnchor),
        isTrue,
      );
      expect(
        pattern.occursOn(LocalDate(2028, 2, 28), start: leapAnchor),
        isFalse,
      );
    });
  });

  group('Invariants', () {
    test('weekly rejects empty or out-of-range weekdays', () {
      expect(
        () => Recurrence.weekly(weekdays: const {}),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => Recurrence.weekly(weekdays: const {0}),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => Recurrence.weekly(weekdays: const {8}),
        throwsA(isA<AssertionError>()),
      );
    });

    test('monthly rejects an impossible day of month', () {
      expect(
        () => Recurrence.monthly(dayOfMonth: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => Recurrence.monthly(dayOfMonth: 32),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
