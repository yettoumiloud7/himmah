import 'package:freezed_annotation/freezed_annotation.dart';

part 'goal_metric_strategy.freezed.dart';

/// How a metric's aggregate state is computed from measured facts
/// (Hive typeId: `HiveTypeIds.goalMetricStrategy`).
///
/// A sealed **value object** (not a bare enum) because [custom] must carry
/// its resolution [CustomStrategy.key], and because the KPI Engine,
/// Reports, Analytics, Dashboards, and AI Coach will all switch over it —
/// sealed exhaustiveness turns a forgotten strategy into a compile error.
///
/// The strategy is *consumed* here only by `GoalMetric`'s own progress
/// math; the KPI engine is deliberately not implemented yet.
@freezed
sealed class GoalMetricStrategy with _$GoalMetricStrategy {
  const GoalMetricStrategy._();

  /// Done / not done; achieved when the 0/1 state reaches 1.
  const factory GoalMetricStrategy.boolean() = BooleanStrategy;

  /// Sum of measured facts ("pages read" — each log adds).
  const factory GoalMetricStrategy.accumulated() = AccumulatedStrategy;

  /// Signed running net total ("savings" — deposits and withdrawals).
  /// Arithmetic matches [accumulated] (floored at zero by invariant);
  /// the distinct name preserves the *intent* of signed inputs for
  /// analytics and UX.
  const factory GoalMetricStrategy.runningTotal() = RunningTotalStrategy;

  /// The most recent measurement wins ("current weight reading").
  const factory GoalMetricStrategy.latestValue() = LatestValueStrategy;

  /// Mean of all measurements (requires `GoalMetric.sampleCount`).
  const factory GoalMetricStrategy.average() = AverageStrategy;

  /// Best (highest) measurement recorded ("max push-ups").
  const factory GoalMetricStrategy.maximum() = MaximumStrategy;

  /// Best (lowest) measurement recorded ("fastest 5k") — achievement
  /// semantics invert: reached when the value is **≤** the target.
  const factory GoalMetricStrategy.minimum() = MinimumStrategy;

  /// A 0–100 reading; latest wins, bounded by the percentage invariants.
  const factory GoalMetricStrategy.percentage() = PercentageStrategy;

  /// Resolved by a future strategy registry (KPI engine / plugins);
  /// behaves as [latestValue] until a resolver claims [key].
  const factory GoalMetricStrategy.custom({required String key}) =
      CustomStrategy;
}
