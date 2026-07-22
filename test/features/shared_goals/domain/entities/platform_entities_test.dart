import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/kpi/domain/entities/kpi_daily.dart';
import 'package:himmah/features/notifications/domain/entities/app_notification.dart';
import 'package:himmah/features/notifications/domain/entities/reminder.dart';
import 'package:himmah/features/profile/domain/entities/user_profile.dart';
import 'package:himmah/features/shared_goals/domain/entities/partnership.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 6);

  group('KpiDaily', () {
    KpiDaily build({double worship = 80}) => KpiDaily(
          meta: SyncMeta.create(now),
          localDate: LocalDate(2026, 7, 3),
          worship: worship,
          discipline: 75,
          learning: 60,
          health: 70,
          productivity: 65,
          relationships: 90,
          lifeScore: 74.2,
          computedAt: now,
        );

    test('holds the six PRD dimensions plus the persisted life score', () {
      final kpi = build();

      expect(kpi.lifeScore, 74.2);
      expect(kpi.localDate.isoString, '2026-07-03');
    });

    test('every score is bounded 0–100 by invariant', () {
      expect(() => build(worship: 101), throwsA(isA<AssertionError>()));
      expect(() => build(worship: -1), throwsA(isA<AssertionError>()));
    });
  });

  group('Reminder', () {
    Reminder build() => Reminder(
          id: 'r1',
          meta: SyncMeta.create(now),
          type: ReminderType.custom,
          minutesOfDay: 21 * 60 + 45,
          label: 'Evening review',
        );

    test('minutesOfDay stays within a day and exposes wall-clock parts',
        () {
      final reminder = build();

      expect(reminder.hour, 21);
      expect(reminder.minute, 45);
      expect(
        () => build().copyWith(minutesOfDay: 1440),
        throwsA(isA<AssertionError>()),
      );
    });

    test('empty weekdays means every day; otherwise only listed days', () {
      expect(build().firesOn(DateTime.friday), isTrue);

      final weekdaysOnly = build().copyWith(
        weekdays: const {DateTime.monday, DateTime.thursday},
      );
      expect(weekdaysOnly.firesOn(DateTime.monday), isTrue);
      expect(weekdaysOnly.firesOn(DateTime.friday), isFalse);
    });

    test('targetId only accompanies goal/habit reminders', () {
      expect(
        () => build().copyWith(targetId: 'g1'),
        throwsA(isA<AssertionError>()),
      );
      final goalReminder = build().copyWith(
        type: ReminderType.goal,
        targetId: 'g1',
      );
      expect(goalReminder.targetId, 'g1');
    });
  });

  group('AppNotification (local-only)', () {
    test('is unread until readAt is stamped', () {
      final notification = AppNotification(
        id: 'n1',
        createdAt: now,
        kind: NotificationKind.partner,
        title: 'New comment from your partner',
      );

      expect(notification.isUnread, isTrue);
      expect(
        notification.copyWith(readAt: now).isUnread,
        isFalse,
      );
    });
  });

  group('UserProfile', () {
    test('identity is the auth uid; Arabic-first locale default', () {
      final profile = UserProfile(
        uid: 'firebase-uid-1',
        meta: SyncMeta.create(now),
        displayName: 'Salim',
      );

      expect(profile.locale, 'ar');
      expect(
        () => profile.copyWith(displayName: ' '),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('Partnership', () {
    Partnership build() => Partnership(
        meta: SyncMeta.create(now),
        memberUids: const ['amina', 'zaid'],
        requestedBy: 'zaid',
      );

    test('pairId derives deterministically from sorted members and '
        'matches the Firestore key convention', () {
      expect(build().pairId, 'amina_zaid');
    });

    test('members must be exactly two, sorted, distinct', () {
      expect(
        () => build().copyWith(memberUids: const ['zaid', 'amina']),
        throwsA(isA<AssertionError>()),
        reason: 'unsorted',
      );
      expect(
        () => build().copyWith(memberUids: const ['same', 'same']),
        throwsA(isA<AssertionError>()),
        reason: 'not distinct',
      );
      expect(
        () => build().copyWith(memberUids: const ['only-one']),
        throwsA(isA<AssertionError>()),
      );
    });

    test('the requester must be a member; partnerOf resolves the other',
        () {
      expect(
        () => build().copyWith(requestedBy: 'stranger'),
        throwsA(isA<AssertionError>()),
      );
      expect(build().partnerOf('zaid'), 'amina');
      expect(build().partnerOf('amina'), 'zaid');
    });

    test('sharing is only possible while active', () {
      expect(build().isActive, isFalse);
      expect(
        build().copyWith(status: PartnershipStatus.active).isActive,
        isTrue,
      );
    });
  });
}
