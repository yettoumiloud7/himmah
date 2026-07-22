import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';

part 'category.freezed.dart';

/// A **user-defined** category — reserved for the custom-categories
/// feature (PRD roadmap V1.5). Hive typeId: `HiveTypeIds.category`.
///
/// Distinct from [GoalCategory]: that enum is the *structural* seven-way
/// KPI axis and never user-editable. A custom Category is organizational
/// flavor that **maps onto** a [GoalCategory] via [dimension], so
/// user-defined organization can never orphan the KPI engine's scoring —
/// the design constraint that makes custom categories safe to add later.
@freezed
abstract class Category with _$Category {
  @Assert('name.trim().isNotEmpty', 'a category needs a name')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Category({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// Display name.
    required String name,

    /// The structural KPI dimension this category attributes to.
    required GoalCategory dimension,

    /// Optional display color (hex); theme default when null.
    String? colorHex,

    /// Optional icon token name from the design system.
    String? icon,
  }) = _Category;
}
