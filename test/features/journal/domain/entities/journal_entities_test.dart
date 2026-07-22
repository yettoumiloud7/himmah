import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/journal/domain/entities/daily_check_in.dart';
import 'package:himmah/features/journal/domain/entities/journal_entry.dart';
import 'package:himmah/features/journal/domain/entities/mood.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 21);
  final today = LocalDate(2026, 7, 3);

  group('JournalEntry', () {
    test('a blank entry has no content; any section counts', () {
      final blank = JournalEntry(meta: SyncMeta.create(now), localDate: today);

      expect(blank.hasContent, isFalse);
      expect(blank.copyWith(mood: Mood.good).hasContent, isTrue);
      expect(
        blank.copyWith(gratitude: const ['My family']).hasContent,
        isTrue,
      );
      expect(
        blank.copyWith(reflection: '  \n  ').hasContent,
        isFalse,
        reason: 'whitespace is not content',
      );
    });

    test('identity is the local date (natural key)', () {
      final entry = JournalEntry(meta: SyncMeta.create(now), localDate: today);

      expect(entry.localDate.isoString, '2026-07-03');
    });
  });

  group('DailyCheckIn', () {
    test('energy is a 1–5 scale when present', () {
      final checkIn = DailyCheckIn(
        meta: SyncMeta.create(now),
        localDate: today,
        mood: Mood.good,
        energy: 4,
      );

      expect(checkIn.energy, 4);
      expect(
        () => checkIn.copyWith(energy: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => checkIn.copyWith(energy: 6),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
