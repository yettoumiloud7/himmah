import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/data/models/goal_codecs.dart';
import 'package:himmah/features/goals/domain/entities/goal_dependency.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric_strategy.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

void main() {
  group('Recurrence codec', () {
    test('every variant round-trips', () {
      final patterns = <Recurrence>[
        Recurrence.oneTime(),
        Recurrence.daily(),
        Recurrence.weekly(weekdays: {DateTime.monday, DateTime.thursday}),
        Recurrence.monthly(dayOfMonth: 31),
        Recurrence.quarterly(),
        Recurrence.yearly(),
      ];

      for (final pattern in patterns) {
        expect(recurrenceFromMap(recurrenceToMap(pattern)), pattern);
      }
    });

    test('weekly encodes sorted weekday lists (stable diffs)', () {
      final pattern = Recurrence.weekly(weekdays: {7, 1, 4});

      expect(recurrenceToMap(pattern)['weekdays'], [1, 4, 7]);
    });

    test('unknown kinds fail loudly', () {
      expect(
        () => recurrenceFromMap(const {'kind': 'lunar'}),
        throwsFormatException,
      );
    });
  });

  group('GoalMetricStrategy codec', () {
    test('every variant round-trips, custom keeps its key', () {
      const strategies = <GoalMetricStrategy>[
        GoalMetricStrategy.boolean(),
        GoalMetricStrategy.accumulated(),
        GoalMetricStrategy.runningTotal(),
        GoalMetricStrategy.latestValue(),
        GoalMetricStrategy.average(),
        GoalMetricStrategy.maximum(),
        GoalMetricStrategy.minimum(),
        GoalMetricStrategy.percentage(),
        GoalMetricStrategy.custom(key: 'quran.khatmah'),
      ];

      for (final strategy in strategies) {
        expect(strategyFromMap(strategyToMap(strategy)), strategy);
      }
    });

    test('unknown kinds fail loudly', () {
      expect(
        () => strategyFromMap(const {'kind': 'median'}),
        throwsFormatException,
      );
    });
  });

  group('GoalMetric codec', () {
    test('round-trips with strategy and samples', () {
      final metric = GoalMetric(
        measurementType: MeasurementType.distance,
        targetValue: 100,
        currentValue: 42.5,
        unit: 'km',
        strategy: GoalMetricStrategy.accumulated(),
        sampleCount: 7,
      );

      expect(metricFromMap(metricToMap(metric)), metric);
    });

    test('round-trips the minimal form (null strategy, defaults)', () {
      final metric = GoalMetric(
        measurementType: MeasurementType.pages,
        targetValue: 300,
      );

      final decoded = metricFromMap(metricToMap(metric));

      expect(decoded, metric);
      expect(decoded.strategy, isNull);
    });
  });

  group('Milestone & GoalDependency codecs', () {
    test('milestone round-trips full and minimal forms', () {
      final full = Milestone(
        id: 'm1',
        title: 'Juz 1',
        isDone: true,
        targetDate: LocalDate(2026, 8, 1),
        note: 'with tajweed',
        completedAt: DateTime.utc(2026, 7, 6, 5, 30),
      );
      final minimal = Milestone(id: 'm2', title: 'Juz 2');

      expect(milestoneFromMap(milestoneToMap(full)), full);
      expect(milestoneFromMap(milestoneToMap(minimal)), minimal);
    });

    test('dependency round-trips', () {
      final dependency = GoalDependency(
        prerequisiteGoalId: 'g0',
        note: 'basics first',
      );

      expect(dependencyFromMap(dependencyToMap(dependency)), dependency);
    });
  });
}
