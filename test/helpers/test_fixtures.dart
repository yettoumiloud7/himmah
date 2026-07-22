import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';
import 'package:himmah/features/habits/domain/entities/habit_frequency.dart';

/// Shared, deterministic domain fixtures for data-layer tests.
final DateTime fixtureNow = DateTime.utc(2026, 7, 6, 9);

/// A minimal valid goal.
Goal goalFixture({String id = 'g1', DateTime? at}) => Goal(
      id: id,
      meta: SyncMeta.create(at ?? fixtureNow),
      title: 'Read Quran daily',
      category: GoalCategory.worship,
      recurrence: const Recurrence.daily(),
      startDate: LocalDate(2026, 1, 1),
    );

/// A minimal valid habit.
Habit habitFixture({String id = 'h1', DateTime? at}) => Habit(
      id: id,
      meta: SyncMeta.create(at ?? fixtureNow),
      title: 'Morning adhkar',
      frequency: HabitFrequency.daily,
    );
