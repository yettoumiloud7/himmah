/// Map codecs for the goals feature's value objects — the **single
/// serialization truth** shared by the Firestore JSON path and the Hive
/// adapters (Task 7 decision: one DTO, two encoders).
///
/// Shape stability contract: every map carries a `kind` discriminator for
/// unions; unknown discriminators fail loudly ([FormatException]) rather
/// than guessing — the record-shape version (`v` in the envelope) governs
/// forward tolerance, not silent fallbacks.
library;

export 'package:himmah/core/utils/codec_helpers.dart';

import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_dependency.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric_strategy.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';


// ---------------------------------------------------------------------------
// Recurrence
// ---------------------------------------------------------------------------

/// Encodes a [Recurrence] as `{kind, ...params}`.
Map<String, dynamic> recurrenceToMap(Recurrence recurrence) =>
    switch (recurrence) {
      OneTimeRecurrence() => {'kind': 'oneTime'},
      DailyRecurrence() => {'kind': 'daily'},
      WeeklyRecurrence(:final weekdays) => {
          'kind': 'weekly',
          'weekdays': weekdays.toList()..sort(),
        },
      MonthlyRecurrence(:final dayOfMonth) => {
          'kind': 'monthly',
          'dayOfMonth': dayOfMonth,
        },
      QuarterlyRecurrence() => {'kind': 'quarterly'},
      YearlyRecurrence() => {'kind': 'yearly'},
    };

/// Decodes a [Recurrence]; throws [FormatException] on unknown kinds.
Recurrence recurrenceFromMap(Map<String, dynamic> map) {
  final kind = map['kind'] as String?;
  switch (kind) {
    case 'oneTime':
      return const Recurrence.oneTime();
    case 'daily':
      return const Recurrence.daily();
    case 'weekly':
      final raw = map['weekdays'] as List<dynamic>? ?? const <dynamic>[];
      return Recurrence.weekly(
        weekdays: raw.map((dynamic d) => d as int).toSet(),
      );
    case 'monthly':
      return Recurrence.monthly(dayOfMonth: map['dayOfMonth'] as int);
    case 'quarterly':
      return const Recurrence.quarterly();
    case 'yearly':
      return const Recurrence.yearly();
    default:
      throw FormatException('unknown recurrence kind: $kind');
  }
}

// ---------------------------------------------------------------------------
// GoalMetricStrategy
// ---------------------------------------------------------------------------

/// Encodes a [GoalMetricStrategy] as `{kind, ...params}`.
Map<String, dynamic> strategyToMap(GoalMetricStrategy strategy) =>
    switch (strategy) {
      BooleanStrategy() => {'kind': 'boolean'},
      AccumulatedStrategy() => {'kind': 'accumulated'},
      RunningTotalStrategy() => {'kind': 'runningTotal'},
      LatestValueStrategy() => {'kind': 'latestValue'},
      AverageStrategy() => {'kind': 'average'},
      MaximumStrategy() => {'kind': 'maximum'},
      MinimumStrategy() => {'kind': 'minimum'},
      PercentageStrategy() => {'kind': 'percentage'},
      CustomStrategy(:final key) => {'kind': 'custom', 'key': key},
    };

/// Decodes a [GoalMetricStrategy]; throws [FormatException] on unknown
/// kinds.
GoalMetricStrategy strategyFromMap(Map<String, dynamic> map) {
  final kind = map['kind'] as String?;
  switch (kind) {
    case 'boolean':
      return const GoalMetricStrategy.boolean();
    case 'accumulated':
      return const GoalMetricStrategy.accumulated();
    case 'runningTotal':
      return const GoalMetricStrategy.runningTotal();
    case 'latestValue':
      return const GoalMetricStrategy.latestValue();
    case 'average':
      return const GoalMetricStrategy.average();
    case 'maximum':
      return const GoalMetricStrategy.maximum();
    case 'minimum':
      return const GoalMetricStrategy.minimum();
    case 'percentage':
      return const GoalMetricStrategy.percentage();
    case 'custom':
      return GoalMetricStrategy.custom(key: map['key'] as String);
    default:
      throw FormatException('unknown strategy kind: $kind');
  }
}

// ---------------------------------------------------------------------------
// GoalMetric
// ---------------------------------------------------------------------------

/// Encodes a [GoalMetric].
Map<String, dynamic> metricToMap(GoalMetric metric) => {
      'measurementType': metric.measurementType.name,
      'targetValue': metric.targetValue,
      'currentValue': metric.currentValue,
      'unit': metric.unit,
      if (metric.strategy != null)
        'strategy': strategyToMap(metric.strategy!),
      'sampleCount': metric.sampleCount,
    };

/// Decodes a [GoalMetric].
GoalMetric metricFromMap(Map<String, dynamic> map) => GoalMetric(
      measurementType:
          MeasurementType.values.byName(map['measurementType'] as String),
      targetValue: (map['targetValue'] as num).toDouble(),
      currentValue: (map['currentValue'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] as String? ?? '',
      strategy: map['strategy'] == null
          ? null
          : strategyFromMap(
              Map<String, dynamic>.from(map['strategy'] as Map),
            ),
      sampleCount: map['sampleCount'] as int? ?? 0,
    );

// ---------------------------------------------------------------------------
// Milestone
// ---------------------------------------------------------------------------

/// Encodes a [Milestone].
Map<String, dynamic> milestoneToMap(Milestone milestone) => {
      'id': milestone.id,
      'title': milestone.title,
      'isDone': milestone.isDone,
      if (milestone.targetDate != null)
        'targetDate': milestone.targetDate!.isoString,
      'note': milestone.note,
      if (milestone.completedAt != null)
        'completedAt': milestone.completedAt!.toIso8601String(),
    };

/// Decodes a [Milestone].
Milestone milestoneFromMap(Map<String, dynamic> map) => Milestone(
      id: map['id'] as String,
      title: map['title'] as String,
      isDone: map['isDone'] as bool? ?? false,
      targetDate: map['targetDate'] == null
          ? null
          : LocalDate.parse(map['targetDate'] as String),
      note: map['note'] as String? ?? '',
      completedAt: map['completedAt'] == null
          ? null
          : DateTime.parse(map['completedAt'] as String),
    );

// ---------------------------------------------------------------------------
// GoalDependency
// ---------------------------------------------------------------------------

/// Encodes a [GoalDependency].
Map<String, dynamic> dependencyToMap(GoalDependency dependency) => {
      'prerequisiteGoalId': dependency.prerequisiteGoalId,
      'note': dependency.note,
    };

/// Decodes a [GoalDependency].
GoalDependency dependencyFromMap(Map<String, dynamic> map) => GoalDependency(
      prerequisiteGoalId: map['prerequisiteGoalId'] as String,
      note: map['note'] as String? ?? '',
    );
