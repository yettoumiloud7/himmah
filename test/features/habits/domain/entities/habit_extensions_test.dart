import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';
import 'package:himmah/features/habits/domain/entities/habit_frequency.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 8);

  Habit buildHabit() => Habit(
        id: 'h1',
        meta: SyncMeta.create(now),
        title: 'Morning adhkar',
        frequency: HabitFrequency.daily,
      );

  group('Habit planning extensions', () {
    test('planning fields are optional and default-safe (additive)', () {
      final habit = buildHabit();

      expect(habit.difficulty, isNull);
      expect(habit.energyLevel, isNull);
      expect(habit.estimatedDuration, isNull);
      expect(habit.searchKeywords, isEmpty);
      expect(habit.metadata, isEmpty);
    });

    test('accepts the full planning profile', () {
      final habit = buildHabit().copyWith(
        difficulty: Difficulty.easy,
        energyLevel: EnergyLevel.low,
        estimatedDuration: const Duration(minutes: 10),
        searchKeywords: const ['adhkar', 'dhikr'],
        metadata: const {'ai.bestTime': 'after_fajr'},
      );

      expect(habit.difficulty, Difficulty.easy);
      expect(habit.energyLevel, EnergyLevel.low);
      expect(habit.metadata['ai.bestTime'], 'after_fajr');
    });

    test('estimated duration must be positive; keywords reject blanks', () {
      expect(
        () => buildHabit().copyWith(estimatedDuration: Duration.zero),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => buildHabit().copyWith(searchKeywords: const ['']),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
