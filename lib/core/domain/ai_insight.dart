import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'ai_insight.freezed.dart';

/// An AI-generated insight or recommendation — **reserved for V2's AI
/// Coach** (System Architecture §2.10); modeled now so the
/// `AIRecommendationPort` seam has a stable return shape from day one.
/// Hive typeId: `HiveTypeIds.aiInsight`.
///
/// [kind] is an open string taxonomy (e.g. `goal_suggestion`,
/// `habit_timing`, `weekly_pattern`) rather than an enum: future model
/// outputs must not require a schema migration to introduce a new kind —
/// unknown kinds render generically.
@freezed
abstract class AiInsight with _$AiInsight {
  @Assert('title.trim().isNotEmpty', 'an insight needs a title')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory AiInsight({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// Open taxonomy discriminator (see class docs).
    required String kind,

    /// Short headline shown in the UI.
    required String title,

    /// The insight body (localized upstream by the generating layer).
    required String body,

    /// Ids of the entities this insight was derived from (goals, logs,
    /// KPI records) — provenance for "why am I seeing this".
    @Default(<String>[]) List<String> sourceRefs,

    /// When the insight was generated (UTC).
    required DateTime generatedAt,

    /// When the user acknowledged/dismissed it; `null` while fresh.
    DateTime? acknowledgedAt,
  }) = _AiInsight;

  const AiInsight._();

  /// Whether the user has not yet acknowledged this insight.
  bool get isFresh => acknowledgedAt == null;
}
