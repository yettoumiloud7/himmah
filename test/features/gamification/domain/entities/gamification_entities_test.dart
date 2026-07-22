import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/gamification/domain/entities/achievement.dart';
import 'package:himmah/features/gamification/domain/entities/badge.dart';
import 'package:himmah/features/gamification/domain/entities/streak.dart';

void main() {
  final day1 = LocalDate(2026, 7, 1);

  group('Streak.record', () {
    test('first completion starts a run of 1', () {
      final streak =
          Streak.initial(StreakSubjectType.habit, subjectId: 'h1')
              .record(day1);

      expect(streak.current, 1);
      expect(streak.longest, 1);
      expect(streak.lastDate, day1);
    });

    test('the next consecutive day extends the run', () {
      final streak = Streak.initial(StreakSubjectType.overall)
          .record(day1)
          .record(day1.addDays(1))
          .record(day1.addDays(2));

      expect(streak.current, 3);
      expect(streak.longest, 3);
    });

    test('a gap restarts at 1 but the record survives', () {
      final streak = Streak.initial(StreakSubjectType.prayer)
          .record(day1)
          .record(day1.addDays(1))
          .record(day1.addDays(5)); // gap

      expect(streak.current, 1);
      expect(streak.longest, 2);
    });

    test('re-logging the same day is idempotent', () {
      final once = Streak.initial(StreakSubjectType.goal, subjectId: 'g1')
          .record(day1);

      expect(once.record(day1), once);
    });

    test('an out-of-order past day is ignored (recompute owns backfill)',
        () {
      final streak =
          Streak.initial(StreakSubjectType.overall).record(day1.addDays(3));

      expect(streak.record(day1), streak);
    });

    test('crosses month boundaries correctly', () {
      final endOfMonth = LocalDate(2026, 7, 31);
      final streak = Streak.initial(StreakSubjectType.overall)
          .record(endOfMonth)
          .record(LocalDate(2026, 8, 1));

      expect(streak.current, 2);
    });
  });

  group('Streak state', () {
    test('isBrokenAsOf tolerates today and yesterday, flags older', () {
      final streak =
          Streak.initial(StreakSubjectType.overall).record(day1);

      expect(streak.isBrokenAsOf(day1), isFalse);
      expect(streak.isBrokenAsOf(day1.addDays(1)), isFalse);
      expect(streak.isBrokenAsOf(day1.addDays(2)), isTrue);
    });

    test('storage key encodes the subject', () {
      expect(
        Streak.initial(StreakSubjectType.habit, subjectId: 'h1').key,
        'habit:h1',
      );
      expect(Streak.initial(StreakSubjectType.overall).key, 'overall:');
    });

    test('the record can never trail the current run (invariant)', () {
      expect(
        () => Streak(
          subjectType: StreakSubjectType.overall,
          current: 5,
          longest: 3,
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('Badge & Achievement', () {
    test('badge identity is its stable code', () {
      final badge = Badge(
        code: 'fajr_champion',
        name: 'Fajr Champion',
        description: '30-day Fajr streak',
        icon: 'sunrise',
        tier: BadgeTier.silver,
      );

      expect(badge.code, 'fajr_champion');
      expect(
        () => badge.copyWith(code: ' '),
        throwsA(isA<AssertionError>()),
      );
    });

    test('achievement records the unlock against the badge code', () {
      final achievement = Achievement(
        meta: SyncMeta.create(DateTime.utc(2026, 7, 3)),
        badgeCode: 'fajr_champion',
        unlockedAt: DateTime.utc(2026, 7, 3, 5, 30),
        sourceRef: 'prayer:',
      );

      expect(achievement.badgeCode, 'fajr_champion');
    });
  });
}
