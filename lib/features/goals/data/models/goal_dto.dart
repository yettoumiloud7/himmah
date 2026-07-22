import 'package:hive_ce/hive.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/data/models/goal_codecs.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';

part 'goal_dto.g.dart';

/// Data-layer model for [Goal] — **one DTO, two encoders** (Task 7
/// decision): [toJson]/[fromJson] (generated) produce the Firestore
/// document; [GoalDtoAdapter] (hand-written) produces the Hive binary.
///
/// Every field is storage-primitive: instants are ISO-8601 UTC strings,
/// enums are `name` strings, value objects are maps via `goal_codecs.dart`.
/// All semantic conversion lives in [GoalDto.fromDomain]/[toDomain].
///
/// Envelope keys follow Database Architecture §2.3 exactly — note
/// [serverUpdatedAt] maps to the wire key `updatedAt` (the authoritative
/// server timestamp; the gateway converts Timestamp↔ISO at the boundary).
@JsonSerializable()
class GoalDto {
  /// Creates the DTO (all conversion happens in the mappers).
  const GoalDto({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.lifecycle,
    required this.recurrence,
    required this.startDate,
    required this.deadline,
    required this.progressPct,
    required this.shareScope,
    required this.sharedWith,
    required this.relatedGoalIds,
    required this.milestones,
    required this.tagIds,
    required this.colorHex,
    required this.icon,
    required this.difficulty,
    required this.energyLevel,
    required this.estimatedDurationSeconds,
    required this.searchKeywords,
    required this.dependencies,
    required this.metric,
    required this.metadata,
    required this.v,
    required this.createdAt,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.deletedAt,
  });

  /// Firestore/JSON decoder (generated).
  factory GoalDto.fromJson(Map<String, dynamic> json) =>
      _$GoalDtoFromJson(json);

  /// Maps the domain aggregate into its storage shape.
  factory GoalDto.fromDomain(Goal goal) => GoalDto(
        id: goal.id,
        title: goal.title,
        description: goal.description,
        category: goal.category.name,
        priority: goal.priority.name,
        lifecycle: goal.lifecycle.name,
        recurrence: recurrenceToMap(goal.recurrence),
        startDate: goal.startDate.isoString,
        deadline: goal.deadline?.isoString,
        progressPct: goal.progressPct,
        shareScope: goal.shareScope.name,
        sharedWith: goal.sharedWith,
        relatedGoalIds: goal.relatedGoalIds,
        milestones:
            goal.milestones.map(milestoneToMap).toList(growable: false),
        tagIds: goal.tagIds,
        colorHex: goal.colorHex,
        icon: goal.icon,
        difficulty: goal.difficulty?.name,
        energyLevel: goal.energyLevel?.name,
        estimatedDurationSeconds: goal.estimatedDuration?.inSeconds,
        searchKeywords: goal.searchKeywords,
        dependencies:
            goal.dependencies.map(dependencyToMap).toList(growable: false),
        metric: goal.metric == null ? null : metricToMap(goal.metric!),
        metadata: goal.metadata,
        v: goal.meta.version,
        createdAt: goal.meta.createdAt.toIso8601String(),
        clientUpdatedAt: goal.meta.updatedAt.toIso8601String(),
        serverUpdatedAt: goal.meta.serverUpdatedAt?.toIso8601String(),
        deletedAt: goal.meta.deletedAt?.toIso8601String(),
      );

  /// Aggregate identity (UUIDv7).
  final String id;

  /// See [Goal.title].
  final String title;

  /// See [Goal.description].
  final String description;

  /// [GoalCategory] as a `name` string.
  final String category;

  /// [GoalPriority] as a `name` string.
  final String priority;

  /// [Lifecycle] as a `name` string.
  final String lifecycle;

  /// Recurrence union as a `{kind, ...}` map (`goal_codecs.dart`).
  final Map<String, dynamic> recurrence;

  /// `yyyy-MM-dd` local-date key.
  final String startDate;

  /// `yyyy-MM-dd`, nullable.
  final String? deadline;

  /// See [Goal.progressPct].
  final int progressPct;

  /// [ShareScope] as a `name` string. High-stakes sync field.
  final String shareScope;

  /// High-stakes sync field.
  final List<String> sharedWith;

  /// See [Goal.relatedGoalIds].
  final List<String> relatedGoalIds;

  /// Milestones as codec maps.
  final List<Map<String, dynamic>> milestones;

  /// See [Goal.tagIds].
  final List<String> tagIds;

  /// See [Goal.colorHex].
  final String? colorHex;

  /// See [Goal.icon].
  final String? icon;

  /// [Difficulty] as a `name` string, nullable.
  final String? difficulty;

  /// [EnergyLevel] as a `name` string, nullable.
  final String? energyLevel;

  /// [Goal.estimatedDuration] in whole seconds, nullable.
  final int? estimatedDurationSeconds;

  /// See [Goal.searchKeywords].
  final List<String> searchKeywords;

  /// Dependencies as codec maps.
  final List<Map<String, dynamic>> dependencies;

  /// Metric as a codec map, nullable (null = completion-only goal).
  final Map<String, dynamic>? metric;

  /// Schemaless extension point (JSON-encodable by domain contract).
  final Map<String, dynamic> metadata;

  /// Envelope: record schema version (Database Architecture §2.3).
  final int v;

  /// Envelope: creation instant, ISO-8601 UTC.
  final String createdAt;

  /// Envelope: latest local-edit instant, ISO-8601 UTC.
  final String clientUpdatedAt;

  /// Envelope: authoritative server timestamp — wire key `updatedAt`.
  @JsonKey(name: 'updatedAt')
  final String? serverUpdatedAt;

  /// Envelope: soft-delete tombstone instant, nullable.
  final String? deletedAt;

  /// Firestore/JSON encoder (generated).
  Map<String, dynamic> toJson() => _$GoalDtoToJson(this);

  /// Maps back to the domain aggregate (inverse of [fromDomain]).
  Goal toDomain() => Goal(
        id: id,
        meta: SyncMeta(
          createdAt: DateTime.parse(createdAt),
          updatedAt: DateTime.parse(clientUpdatedAt),
          serverUpdatedAt: serverUpdatedAt == null
              ? null
              : DateTime.parse(serverUpdatedAt!),
          deletedAt: deletedAt == null ? null : DateTime.parse(deletedAt!),
          version: v,
        ),
        title: title,
        description: description,
        category: GoalCategory.values.byName(category),
        priority: GoalPriority.values.byName(priority),
        lifecycle: Lifecycle.values.byName(lifecycle),
        recurrence: recurrenceFromMap(recurrence),
        startDate: LocalDate.parse(startDate),
        deadline: deadline == null ? null : LocalDate.parse(deadline!),
        progressPct: progressPct,
        shareScope: ShareScope.values.byName(shareScope),
        sharedWith: sharedWith,
        relatedGoalIds: relatedGoalIds,
        milestones:
            milestones.map(milestoneFromMap).toList(growable: false),
        tagIds: tagIds,
        colorHex: colorHex,
        icon: icon,
        difficulty:
            difficulty == null ? null : Difficulty.values.byName(difficulty!),
        energyLevel: energyLevel == null
            ? null
            : EnergyLevel.values.byName(energyLevel!),
        estimatedDuration: estimatedDurationSeconds == null
            ? null
            : Duration(seconds: estimatedDurationSeconds!),
        searchKeywords: searchKeywords,
        dependencies:
            dependencies.map(dependencyFromMap).toList(growable: false),
        metric: metric == null ? null : metricFromMap(metric!),
        metadata: metadata,
      );
}

/// Hand-written Hive adapter for [GoalDto] (typeId
/// `HiveTypeIds.goal`).
///
/// **Field-index law (Database Architecture §2.7):** indices below are
/// append-only and permanent. Current allocation 0–28; a removed field's
/// index is retired forever, new fields append after the highest index.
class GoalDtoAdapter extends TypeAdapter<GoalDto> {
  @override
  final int typeId = HiveTypeIds.goal;

  @override
  GoalDto read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return GoalDto(
      id: fields[0] as String,
      title: fields[1] as String,
      description: fields[2] as String? ?? '',
      category: fields[3] as String,
      priority: fields[4] as String,
      lifecycle: fields[5] as String,
      recurrence: Map<String, dynamic>.from(fields[6] as Map),
      startDate: fields[7] as String,
      deadline: fields[8] as String?,
      progressPct: fields[9] as int? ?? 0,
      shareScope: fields[10] as String,
      sharedWith: stringList(fields[11] as List<dynamic>?),
      relatedGoalIds: stringList(fields[12] as List<dynamic>?),
      milestones: mapList(fields[13] as List<dynamic>?),
      tagIds: stringList(fields[14] as List<dynamic>?),
      colorHex: fields[15] as String?,
      icon: fields[16] as String?,
      difficulty: fields[17] as String?,
      energyLevel: fields[18] as String?,
      estimatedDurationSeconds: fields[19] as int?,
      searchKeywords: stringList(fields[20] as List<dynamic>?),
      dependencies: mapList(fields[21] as List<dynamic>?),
      metric: fields[22] == null
          ? null
          : Map<String, dynamic>.from(fields[22] as Map),
      metadata: fields[23] == null
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(fields[23] as Map),
      v: fields[24] as int? ?? 1,
      createdAt: fields[25] as String,
      clientUpdatedAt: fields[26] as String,
      serverUpdatedAt: fields[27] as String?,
      deletedAt: fields[28] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, GoalDto obj) {
    writer
      ..writeByte(29)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.category)
      ..writeByte(4)
      ..write(obj.priority)
      ..writeByte(5)
      ..write(obj.lifecycle)
      ..writeByte(6)
      ..write(obj.recurrence)
      ..writeByte(7)
      ..write(obj.startDate)
      ..writeByte(8)
      ..write(obj.deadline)
      ..writeByte(9)
      ..write(obj.progressPct)
      ..writeByte(10)
      ..write(obj.shareScope)
      ..writeByte(11)
      ..write(obj.sharedWith)
      ..writeByte(12)
      ..write(obj.relatedGoalIds)
      ..writeByte(13)
      ..write(obj.milestones)
      ..writeByte(14)
      ..write(obj.tagIds)
      ..writeByte(15)
      ..write(obj.colorHex)
      ..writeByte(16)
      ..write(obj.icon)
      ..writeByte(17)
      ..write(obj.difficulty)
      ..writeByte(18)
      ..write(obj.energyLevel)
      ..writeByte(19)
      ..write(obj.estimatedDurationSeconds)
      ..writeByte(20)
      ..write(obj.searchKeywords)
      ..writeByte(21)
      ..write(obj.dependencies)
      ..writeByte(22)
      ..write(obj.metric)
      ..writeByte(23)
      ..write(obj.metadata)
      ..writeByte(24)
      ..write(obj.v)
      ..writeByte(25)
      ..write(obj.createdAt)
      ..writeByte(26)
      ..write(obj.clientUpdatedAt)
      ..writeByte(27)
      ..write(obj.serverUpdatedAt)
      ..writeByte(28)
      ..write(obj.deletedAt);
  }
}
