import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric_strategy.dart';
import 'package:himmah/features/goals/domain/entities/goal_template.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 8);

  GoalMetric metric({
    MeasurementType type = MeasurementType.number,
    double target = 100,
    double current = 0,
    String unit = '',
    GoalMetricStrategy? strategy,
    int samples = 0,
  }) =>
      GoalMetric(
        measurementType: type,
        targetValue: target,
        currentValue: current,
        unit: unit,
        strategy: strategy,
        sampleCount: samples,
      );

  group('GoalMetric invariants', () {
    test('target must be positive; progress non-negative', () {
      expect(() => metric(target: 0), throwsA(isA<AssertionError>()));
      expect(() => metric(current: -1), throwsA(isA<AssertionError>()));
    });

    test('boolean metrics are target 1 with current 0/1 and cannot use '
        'a non-boolean strategy', () {
      expect(
        metric(type: MeasurementType.boolean, target: 1, current: 1)
            .isAchieved,
        isTrue,
      );
      expect(
        () => metric(type: MeasurementType.boolean, target: 2),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => metric(
          type: MeasurementType.boolean,
          target: 1,
          strategy: const GoalMetricStrategy.accumulated(),
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('percentage values are bounded by 100', () {
      expect(
        () => metric(type: MeasurementType.percentage, target: 101),
        throwsA(isA<AssertionError>()),
      );
    });

    test('custom measurement requires a unit', () {
      expect(
        () => metric(type: MeasurementType.custom),
        throwsA(isA<AssertionError>()),
      );
      expect(
        metric(type: MeasurementType.custom, unit: 'juz').unit,
        'juz',
      );
    });
  });

  group('Effective strategy defaults', () {
    test('inferred from measurement type when unset', () {
      expect(
        metric(type: MeasurementType.boolean, target: 1).effectiveStrategy,
        const GoalMetricStrategy.boolean(),
      );
      expect(
        metric(type: MeasurementType.percentage).effectiveStrategy,
        const GoalMetricStrategy.percentage(),
      );
      expect(
        metric(type: MeasurementType.pages).effectiveStrategy,
        const GoalMetricStrategy.accumulated(),
      );
    });

    test('an explicit strategy wins', () {
      expect(
        metric(strategy: const GoalMetricStrategy.maximum())
            .effectiveStrategy,
        const GoalMetricStrategy.maximum(),
      );
    });
  });

  group('recordMeasurement per strategy', () {
    test('accumulated sums facts and counts samples', () {
      final result = metric(type: MeasurementType.pages, target: 300)
          .recordMeasurement(20)
          .recordMeasurement(15);

      expect(result.currentValue, 35);
      expect(result.sampleCount, 2);
      expect(result.progressPct, 12);
    });

    test('latestValue replaces; percentage clamps to 100', () {
      final latest = metric(
        strategy: const GoalMetricStrategy.latestValue(),
      ).recordMeasurement(40).recordMeasurement(25);
      expect(latest.currentValue, 25);

      final pct = metric(type: MeasurementType.percentage, target: 80)
          .recordMeasurement(150);
      expect(pct.currentValue, 100);
    });

    test('average maintains a true incremental mean via sampleCount', () {
      final result = metric(
        strategy: const GoalMetricStrategy.average(),
        target: 8,
      ).recordMeasurement(6).recordMeasurement(10).recordMeasurement(8);

      expect(result.currentValue, 8);
      expect(result.sampleCount, 3);
      expect(result.isAchieved, isTrue);
    });

    test('maximum keeps the best; minimum keeps the lowest after the '
        'first sample', () {
      final maxed = metric(
        strategy: const GoalMetricStrategy.maximum(),
        target: 50,
      ).recordMeasurement(30).recordMeasurement(20);
      expect(maxed.currentValue, 30);

      final fastest = metric(
        strategy: const GoalMetricStrategy.minimum(),
        target: 25,
      ).recordMeasurement(31).recordMeasurement(28).recordMeasurement(30);
      expect(fastest.currentValue, 28);
    });

    test('boolean caps at 1 and floors at 0 through any sequence', () {
      final done = metric(type: MeasurementType.boolean, target: 1)
          .recordMeasurement(5);
      expect(done.currentValue, 1);
      expect(done.recordMeasurement(0).currentValue, 0);
    });
  });

  group('Strategy-aware achievement & progress', () {
    test('minimum inverts: achieved at or below target, never before a '
        'sample exists', () {
      final untouched = metric(
        strategy: const GoalMetricStrategy.minimum(),
        target: 25,
      );
      expect(untouched.isAchieved, isFalse);
      expect(untouched.progressFraction, 0);

      final improving = untouched.recordMeasurement(30);
      expect(improving.isAchieved, isFalse);
      expect(improving.progressFraction, closeTo(25 / 30, 1e-9));

      expect(improving.recordMeasurement(24).isAchieved, isTrue);
      expect(improving.recordMeasurement(24).progressFraction, 1);
    });

    test('average reports no progress before the first sample', () {
      expect(
        metric(strategy: const GoalMetricStrategy.average())
            .progressFraction,
        0,
      );
    });

    test('overshoot clamps at 100% for standard strategies', () {
      final over = metric(target: 10, current: 12);
      expect(over.progressFraction, 1);
      expect(over.isAchieved, isTrue);
    });

    test('custom carries its resolution key and defaults to latest '
        'behavior', () {
      final custom = metric(
        type: MeasurementType.custom,
        unit: 'khatmah',
        strategy: const GoalMetricStrategy.custom(key: 'quran.khatmah'),
      ).recordMeasurement(2).recordMeasurement(3);

      expect(custom.currentValue, 3);
      expect(
        custom.effectiveStrategy,
        const GoalMetricStrategy.custom(key: 'quran.khatmah'),
      );
    });
  });

  group('Integration with Goal, GoalTemplate, GoalLog', () {
    test('a goal without a metric behaves exactly as before', () {
      final goal = Goal(
        id: 'g1',
        meta: SyncMeta.create(now),
        title: 'Pray Fajr in the masjid',
        category: GoalCategory.worship,
        recurrence: const Recurrence.daily(),
        startDate: LocalDate(2026, 1, 1),
      );

      expect(goal.metric, isNull);
      expect(goal.isMeasurable, isFalse);
    });

    test('template instantiation resets metric progress and samples', () {
      final template = GoalTemplate(
        id: 't1',
        meta: SyncMeta.create(now),
        name: 'Run 100 km this month',
        category: GoalCategory.health,
        recurrence: const Recurrence.daily(),
        metric: metric(
          type: MeasurementType.distance,
          target: 100,
          current: 40,
          samples: 4,
          unit: 'km',
        ),
      );

      final goal = template.instantiate(
        goalId: 'g-new',
        meta: SyncMeta.create(now),
        startDate: LocalDate(2026, 8, 1),
      );

      expect(goal.metric!.targetValue, 100);
      expect(goal.metric!.currentValue, 0);
      expect(goal.metric!.unit, 'km');
    });

    test('GoalLog carries the per-day measured fact, never negative', () {
      final log = GoalLog(
        id: 'l1',
        meta: SyncMeta.create(now),
        goalId: 'g1',
        localDate: LocalDate(2026, 7, 3),
        status: CompletionStatus.completed,
        loggedAt: now,
        measuredValue: 5,
      );

      expect(log.measuredValue, 5);
      expect(
        () => log.copyWith(measuredValue: -1),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
