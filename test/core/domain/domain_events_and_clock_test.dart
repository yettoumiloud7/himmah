import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/domain_clock.dart';
import 'package:himmah/core/domain/domain_event.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/gamification/domain/events/gamification_events.dart';
import 'package:himmah/features/goals/domain/events/goal_events.dart';
import 'package:himmah/features/habits/domain/events/habit_events.dart';
import 'package:himmah/features/notifications/domain/entities/reminder.dart';
import 'package:himmah/features/notifications/domain/events/notification_events.dart';

import '../../helpers/fixed_domain_clock.dart';

void main() {
  final at = DateTime.utc(2026, 7, 3, 12);

  group('DomainEvent contract (reserved seam)', () {
    test('every concrete event satisfies the base contract with a '
        'semantic aggregateId', () {
      final events = <DomainEvent>[
        GoalCompletedEvent(
          eventId: 'e1',
          occurredAt: at,
          goalId: 'g1',
          localDate: LocalDate(2026, 7, 3),
          status: CompletionStatus.completed,
        ),
        HabitCheckedEvent(
          eventId: 'e2',
          occurredAt: at,
          habitId: 'h1',
          localDate: LocalDate(2026, 7, 3),
          status: CompletionStatus.completed,
        ),
        BadgeUnlockedEvent(
          eventId: 'e3',
          occurredAt: at,
          badgeCode: 'fajr_champion',
        ),
        ReminderTriggeredEvent(
          eventId: 'e4',
          occurredAt: at,
          reminderId: 'r1',
          type: ReminderType.prayer,
        ),
      ];

      expect(
        events.map((e) => e.aggregateId),
        ['g1', 'h1', 'fajr_champion', 'r1'],
      );
      for (final event in events) {
        expect(event.occurredAt, at);
        expect(event.eventId, isNotEmpty);
      }
    });

    test('events are value objects — equal by content', () {
      final a = BadgeUnlockedEvent(
        eventId: 'e3',
        occurredAt: at,
        badgeCode: 'fajr_champion',
      );
      final b = BadgeUnlockedEvent(
        eventId: 'e3',
        occurredAt: at,
        badgeCode: 'fajr_champion',
      );

      expect(a, b);
    });
  });

  group('DomainClock', () {
    test('the system clock reports UTC now and the local calendar day',
        () {
      const clock = SystemDomainClock();

      expect(clock.nowUtc().isUtc, isTrue);
      expect(clock.today(), LocalDate.fromDateTime(DateTime.now()));
    });

    test('a fixed clock pins time deterministically for tests', () {
      final clock = FixedDomainClock(DateTime.utc(2026, 7, 3, 23, 30));

      expect(clock.nowUtc(), DateTime.utc(2026, 7, 3, 23, 30));
      expect(
        clock.today(),
        LocalDate.fromDateTime(
          DateTime.utc(2026, 7, 3, 23, 30).toLocal(),
        ),
      );
    });
  });
}
