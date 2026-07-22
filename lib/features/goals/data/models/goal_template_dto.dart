import 'package:hive_ce/hive.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/features/goals/data/models/goal_codecs.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_template.dart';

part 'goal_template_dto.g.dart';

/// Data-layer model for [GoalTemplate]. Pattern and envelope: see
/// `GoalDto`.
@JsonSerializable()
class GoalTemplateDto {
  /// Creates the DTO.
  const GoalTemplateDto({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.priority,
    required this.recurrence,
    required this.difficulty,
    required this.energyLevel,
    required this.estimatedDurationSeconds,
    required this.metric,
    required this.defaultMilestones,
    required this.tagIds,
    required this.searchKeywords,
    required this.metadata,
    required this.colorHex,
    required this.icon,
    required this.v,
    required this.createdAt,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.deletedAt,
  });

  /// Firestore/JSON decoder (generated).
  factory GoalTemplateDto.fromJson(Map<String, dynamic> json) =>
      _$GoalTemplateDtoFromJson(json);

  /// Maps the domain blueprint into its storage shape.
  factory GoalTemplateDto.fromDomain(GoalTemplate template) =>
      GoalTemplateDto(
        id: template.id,
        name: template.name,
        description: template.description,
        category: template.category.name,
        priority: template.priority.name,
        recurrence: recurrenceToMap(template.recurrence),
        difficulty: template.difficulty?.name,
        energyLevel: template.energyLevel?.name,
        estimatedDurationSeconds: template.estimatedDuration?.inSeconds,
        metric:
            template.metric == null ? null : metricToMap(template.metric!),
        defaultMilestones: template.defaultMilestones
            .map(milestoneToMap)
            .toList(growable: false),
        tagIds: template.tagIds,
        searchKeywords: template.searchKeywords,
        metadata: template.metadata,
        colorHex: template.colorHex,
        icon: template.icon,
        v: template.meta.version,
        createdAt: template.meta.createdAt.toIso8601String(),
        clientUpdatedAt: template.meta.updatedAt.toIso8601String(),
        serverUpdatedAt: template.meta.serverUpdatedAt?.toIso8601String(),
        deletedAt: template.meta.deletedAt?.toIso8601String(),
      );

  /// UUIDv7 identity.
  final String id;

  /// Template display name.
  final String name;

  /// Default description.
  final String description;

  /// [GoalCategory] as a `name` string.
  final String category;

  /// [GoalPriority] as a `name` string.
  final String priority;

  /// Recurrence union as a codec map.
  final Map<String, dynamic> recurrence;

  /// [Difficulty] as a `name` string, nullable.
  final String? difficulty;

  /// [EnergyLevel] as a `name` string, nullable.
  final String? energyLevel;

  /// Estimated duration in whole seconds, nullable.
  final int? estimatedDurationSeconds;

  /// Blueprint metric as a codec map, nullable.
  final Map<String, dynamic>? metric;

  /// Blueprint milestones as codec maps.
  final List<Map<String, dynamic>> defaultMilestones;

  /// Default tag references.
  final List<String> tagIds;

  /// Search terms/synonyms.
  final List<String> searchKeywords;

  /// Schemaless extension point.
  final Map<String, dynamic> metadata;

  /// Optional color token.
  final String? colorHex;

  /// Optional icon token.
  final String? icon;

  /// Envelope (Database Architecture §2.3).
  final int v;

  /// Envelope: creation instant.
  final String createdAt;

  /// Envelope: latest local edit.
  final String clientUpdatedAt;

  /// Envelope: server timestamp — wire key `updatedAt`.
  @JsonKey(name: 'updatedAt')
  final String? serverUpdatedAt;

  /// Envelope: tombstone instant.
  final String? deletedAt;

  /// Firestore/JSON encoder (generated).
  Map<String, dynamic> toJson() => _$GoalTemplateDtoToJson(this);

  /// Maps back to the domain blueprint.
  GoalTemplate toDomain() => GoalTemplate(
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
        name: name,
        description: description,
        category: GoalCategory.values.byName(category),
        priority: GoalPriority.values.byName(priority),
        recurrence: recurrenceFromMap(recurrence),
        difficulty:
            difficulty == null ? null : Difficulty.values.byName(difficulty!),
        energyLevel: energyLevel == null
            ? null
            : EnergyLevel.values.byName(energyLevel!),
        estimatedDuration: estimatedDurationSeconds == null
            ? null
            : Duration(seconds: estimatedDurationSeconds!),
        metric: metric == null ? null : metricFromMap(metric!),
        defaultMilestones:
            defaultMilestones.map(milestoneFromMap).toList(growable: false),
        tagIds: tagIds,
        searchKeywords: searchKeywords,
        metadata: metadata,
        colorHex: colorHex,
        icon: icon,
      );
}

/// Hand-written Hive adapter (typeId `HiveTypeIds.goalTemplate`).
/// Field-index law: append-only; current allocation 0–20.
class GoalTemplateDtoAdapter extends TypeAdapter<GoalTemplateDto> {
  @override
  final int typeId = HiveTypeIds.goalTemplate;

  @override
  GoalTemplateDto read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return GoalTemplateDto(
      id: fields[0] as String,
      name: fields[1] as String,
      description: fields[2] as String? ?? '',
      category: fields[3] as String,
      priority: fields[4] as String,
      recurrence: Map<String, dynamic>.from(fields[5] as Map),
      difficulty: fields[6] as String?,
      energyLevel: fields[7] as String?,
      estimatedDurationSeconds: fields[8] as int?,
      metric: fields[9] == null
          ? null
          : Map<String, dynamic>.from(fields[9] as Map),
      defaultMilestones: mapList(fields[10] as List<dynamic>?),
      tagIds: stringList(fields[11] as List<dynamic>?),
      searchKeywords: stringList(fields[12] as List<dynamic>?),
      metadata: fields[13] == null
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(fields[13] as Map),
      colorHex: fields[14] as String?,
      icon: fields[15] as String?,
      v: fields[16] as int? ?? 1,
      createdAt: fields[17] as String,
      clientUpdatedAt: fields[18] as String,
      serverUpdatedAt: fields[19] as String?,
      deletedAt: fields[20] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, GoalTemplateDto obj) {
    writer
      ..writeByte(21)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.category)
      ..writeByte(4)
      ..write(obj.priority)
      ..writeByte(5)
      ..write(obj.recurrence)
      ..writeByte(6)
      ..write(obj.difficulty)
      ..writeByte(7)
      ..write(obj.energyLevel)
      ..writeByte(8)
      ..write(obj.estimatedDurationSeconds)
      ..writeByte(9)
      ..write(obj.metric)
      ..writeByte(10)
      ..write(obj.defaultMilestones)
      ..writeByte(11)
      ..write(obj.tagIds)
      ..writeByte(12)
      ..write(obj.searchKeywords)
      ..writeByte(13)
      ..write(obj.metadata)
      ..writeByte(14)
      ..write(obj.colorHex)
      ..writeByte(15)
      ..write(obj.icon)
      ..writeByte(16)
      ..write(obj.v)
      ..writeByte(17)
      ..write(obj.createdAt)
      ..writeByte(18)
      ..write(obj.clientUpdatedAt)
      ..writeByte(19)
      ..write(obj.serverUpdatedAt)
      ..writeByte(20)
      ..write(obj.deletedAt);
  }
}
