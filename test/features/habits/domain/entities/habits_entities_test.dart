import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';
import 'package:himmah/features/habits/domain/entities/habit_frequency.dart';
import 'package:himmah/features/habits/domain/entities/habit_log.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 8);

  Habit buildHabit() => Habit(
        id: 'h1',
        meta: SyncMeta.create(now),
        title: 'Gym session',
        frequency: HabitFrequency.weekly,
        targetPerPeriod: 3,
      );

  group('Habit invariants', () {
    test('rejects a blank title and a zero quota', () {
      expect(
        () => buildHabit().copyWith(title: ' '),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => buildHabit().copyWith(targetPerPeriod: 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('rejects out-of-range preferred weekdays', () {
      expect(
        () => buildHabit().copyWith(preferredWeekdays: const {0}),
        throwsA(isA<AssertionError>()),
      );
      expect(
        buildHabit()
            .copyWith(
              preferredWeekdays: const {DateTime.monday, DateTime.thursday},
            )
            .preferredWeekdays,
        hasLength(2),
      );
    });

    test('sharing parity with Goal: private cannot carry sharedWith, '
        'isShared requires both scope and partners', () {
      expect(
        () => buildHabit().copyWith(sharedWith: const ['partnerUid']),
        throwsA(isA<AssertionError>()),
      );

      final shared = buildHabit().copyWith(
        shareScope: ShareScope.shared,
        sharedWith: const ['partnerUid'],
      );
      expect(shared.isShared, isTrue);
      expect(buildHabit().isShared, isFalse);
    });
  });

  group('HabitLog status↔percentage law', () {
    HabitLog log(CompletionStatus status, int pct) => HabitLog(
          id: 'hl1',
          meta: SyncMeta.create(now),
          habitId: 'h1',
          localDate: LocalDate(2026, 7, 3),
          status: status,
          completionPct: pct,
          loggedAt: now,
        );

    test('mirrors the shared law exactly', () {
      expect(log(CompletionStatus.completed, 100).completionPct, 100);
      expect(log(CompletionStatus.partial, 40).completionPct, 40);
      expect(
        () => log(CompletionStatus.skipped, 50),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
