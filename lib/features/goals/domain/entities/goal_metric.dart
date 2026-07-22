import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric_strategy.dart';

part 'goal_metric.freezed.dart';

/// What a [GoalMetric] measures (Hive typeId:
/// `HiveTypeIds.measurementType`).
///
/// Two axes deliberately share one enum for UX directness: the pure
/// measurement *kinds* (boolean, number, duration, percentage, counter,
/// money) and the quantity *families* users actually think in (distance,
/// weight, pages, minutes, hours). Picking `pages` vs `number` changes
/// input affordances even though both are numeric — that distinction is
/// worth a value. The [GoalMetric.unit] field carries the concrete unit
/// (`km`, `kg`, `DZD`, a custom label); unit *resolution and formatting*
/// are presentation concerns, never domain logic.
enum MeasurementType {
  /// Done / not done. Target is 1; current is 0 or 1 (invariant).
  boolean,

  /// A plain numeric quantity.
  number,

  /// A time span entered freely (HH:MM style input).
  duration,

  /// A percentage; target and current are ≤ 100 (invariant).
  percentage,

  /// A tally incremented in whole steps.
  counter,

  /// A monetary amount; [GoalMetric.unit] holds the currency code
  /// (e.g. `DZD`). Personal-goal tracking, not accounting — values are
  /// doubles by design; no ledger arithmetic is built on them.
  money,

  /// A distance quantity (`km`/`mi` via [GoalMetric.unit]).
  distance,

  /// A weight quantity (`kg`/`lb` via [GoalMetric.unit]).
  weight,

  /// A page count (reading goals).
  pages,

  /// Minutes preset — a duration family with minute-granular input.
  minutes,

  /// Hours preset — a duration family with hour-granular input.
  hours,

  /// A user-defined unit; [GoalMetric.unit] is required (invariant).
  custom,
}

/// Measurable progress attached to a goal (Hive typeId:
/// `HiveTypeIds.goalMetric`) — the PRD's "measurable KPIs" made concrete
/// at the goal level.
///
/// Embedded, optional value object: `Goal.metric == null` means a pure
/// completion-based goal — the entire pre-metrics model remains valid
/// unchanged (backward-compatible by construction).
///
/// State vs fact: [currentValue] is the aggregate's running state;
/// per-day measured facts live on `GoalLog.measuredValue`. For cumulative
/// metrics, use cases maintain `currentValue` as the sum of log facts —
/// this object never reaches across aggregates itself.
@freezed
abstract class GoalMetric with _$GoalMetric {
  @Assert('targetValue > 0', 'a metric needs a positive target')
  @Assert('currentValue >= 0', 'progress cannot be negative')
  @Assert(
    'measurementType != MeasurementType.boolean || '
        '(targetValue == 1 && (currentValue == 0 || currentValue == 1))',
    'a boolean metric is target 1 with current 0 or 1',
  )
  @Assert(
    'measurementType != MeasurementType.percentage || '
        '(targetValue <= 100 && currentValue <= 100)',
    'percentage values are bounded by 100',
  )
  @Assert(
    'measurementType != MeasurementType.custom || unit.trim().isNotEmpty',
    'a custom measurement requires a unit',
  )
  @Assert('sampleCount >= 0', 'sampleCount cannot be negative')
  @Assert(
    'measurementType != MeasurementType.boolean || strategy == null '
        '|| strategy is BooleanStrategy',
    'a boolean metric can only use the boolean strategy',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory GoalMetric({
    /// What is being measured.
    required MeasurementType measurementType,

    /// The target to reach. Positive by invariant.
    required double targetValue,

    /// Progress accumulated toward the target (monotone semantics —
    /// "amount achieved", ≥ 0). Approach-from-above goals record the
    /// amount achieved, not the raw reading; a signed `direction` field
    /// is a documented future additive extension if ever needed.
    @Default(0) double currentValue,

    /// Concrete unit: `km`, `kg`, `pages`, a currency code, or a custom
    /// label. Required for [MeasurementType.custom]; otherwise optional
    /// (presentation resolves sensible defaults).
    @Default('') String unit,

    /// How aggregate state is computed from measured facts. Null means
    /// "inferred from [measurementType]" — see [effectiveStrategy].
    GoalMetricStrategy? strategy,

    /// Number of measurements recorded — required state for [
    /// GoalMetricStrategy.average] and the has-data gate for
    /// [GoalMetricStrategy.minimum]; maintained for every strategy.
    @Default(0) int sampleCount,
  }) = _GoalMetric;

  const GoalMetric._();

  /// The strategy in effect: the explicit [strategy], or the natural
  /// default for [measurementType] (boolean→boolean,
  /// percentage→percentage, everything else→accumulated).
  GoalMetricStrategy get effectiveStrategy =>
      strategy ??
      switch (measurementType) {
        MeasurementType.boolean => const GoalMetricStrategy.boolean(),
        MeasurementType.percentage =>
          const GoalMetricStrategy.percentage(),
        _ => const GoalMetricStrategy.accumulated(),
      };

  /// Progress toward the target, clamped to 0–1 (overshoot celebrates
  /// at 100%, never breaks layouts). Strategy-aware: [MinimumStrategy]
  /// inverts (smaller is better) and reports 0 until a sample exists.
  double get progressFraction => switch (effectiveStrategy) {
        MinimumStrategy() when sampleCount == 0 => 0,
        MinimumStrategy() when currentValue <= targetValue => 1,
        MinimumStrategy() =>
          (targetValue / currentValue).clamp(0.0, 1.0).toDouble(),
        AverageStrategy() when sampleCount == 0 => 0,
        _ => (currentValue / targetValue).clamp(0.0, 1.0).toDouble(),
      };

  /// [progressFraction] as a rounded 0–100 integer.
  int get progressPct => (progressFraction * 100).round();

  /// Whether the target has been reached — strategy-aware:
  /// [MinimumStrategy] achieves at or **below** target;
  /// minimum/average require at least one sample.
  bool get isAchieved => switch (effectiveStrategy) {
        MinimumStrategy() =>
          sampleCount > 0 && currentValue <= targetValue,
        AverageStrategy() =>
          sampleCount > 0 && currentValue >= targetValue,
        _ => currentValue >= targetValue,
      };

  /// Folds one measured fact (a `GoalLog.measuredValue`) into aggregate
  /// state per [effectiveStrategy] — the single write path use cases
  /// call after logging. [custom] behaves as latest-value until a
  /// registry claims its key.
  GoalMetric recordMeasurement(double value) {
    final nextCount = sampleCount + 1;
    final double next = switch (effectiveStrategy) {
      BooleanStrategy() => value > 0 ? 1 : 0,
      AccumulatedStrategy() ||
      RunningTotalStrategy() =>
        (currentValue + value).clamp(0.0, double.infinity).toDouble(),
      LatestValueStrategy() ||
      CustomStrategy() =>
        value.clamp(0.0, double.infinity).toDouble(),
      PercentageStrategy() => value.clamp(0.0, 100.0).toDouble(),
      AverageStrategy() =>
        (((currentValue * sampleCount) + value) / nextCount)
            .clamp(0.0, double.infinity)
            .toDouble(),
      MaximumStrategy() => value > currentValue ? value : currentValue,
      MinimumStrategy() => sampleCount == 0
          ? value.clamp(0.0, double.infinity).toDouble()
          : (value < currentValue ? value : currentValue),
    };
    return copyWith(currentValue: next, sampleCount: nextCount);
  }

  /// This metric advanced by [delta] (negative to correct downward).
  /// Floors at 0; boolean metrics additionally cap at 1 so repeated
  /// advances stay invariant-safe.
  GoalMetric advanceBy(double delta) {
    final upper = measurementType == MeasurementType.boolean
        ? 1.0
        : double.infinity;
    final next = (currentValue + delta).clamp(0.0, upper).toDouble();
    return copyWith(currentValue: next);
  }
}
