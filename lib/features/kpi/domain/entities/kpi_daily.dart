import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'kpi_daily.freezed.dart';

/// One day's precomputed KPI scores (PRD KPI Framework; Database
/// Architecture §2.4 `kpi_daily`; Hive typeId: `HiveTypeIds.kpiDaily`).
///
/// **Natural-key aggregate:** identity is [localDate]; storage key is
/// `localDate.isoString` — recomputes are idempotent upserts (Database
/// Architecture D4). Scores are computed **on-device, incrementally, on
/// write** (System Architecture §4 Decision 1); this record is the
/// dashboard's read model — the dashboard never touches raw logs.
///
/// The six named dimensions mirror the PRD's KPI framework exactly; all
/// scores are 0–100 by invariant. [lifeScore] is persisted (not derived at
/// read time) so historical Life Scores remain stable if category weights
/// become user-configurable later (PRD: customizable weights, future).
@freezed
abstract class KpiDaily with _$KpiDaily {
  @Assert(
    'worship >= 0 && worship <= 100 && '
        'discipline >= 0 && discipline <= 100 && '
        'learning >= 0 && learning <= 100 && '
        'health >= 0 && health <= 100 && '
        'productivity >= 0 && productivity <= 100 && '
        'relationships >= 0 && relationships <= 100 && '
        'lifeScore >= 0 && lifeScore <= 100',
    'every KPI score is a 0–100 value',
  )
  const factory KpiDaily({
    /// Sync envelope.
    required SyncMeta meta,

    /// Identity: the local calendar day these scores describe.
    required LocalDate localDate,

    /// Worship dimension score (PRD weight 25%).
    required double worship,

    /// Discipline dimension score (PRD weight 20%).
    required double discipline,

    /// Learning dimension score (PRD weight 15%).
    required double learning,

    /// Health dimension score (PRD weight 15%).
    required double health,

    /// Productivity dimension score (PRD weight 15%).
    required double productivity,

    /// Relationships dimension score (PRD weight 10%).
    required double relationships,

    /// The weighted overall Life Score, persisted at computation time.
    required double lifeScore,

    /// When the KPI engine last computed this record (UTC).
    required DateTime computedAt,
  }) = _KpiDaily;
}
