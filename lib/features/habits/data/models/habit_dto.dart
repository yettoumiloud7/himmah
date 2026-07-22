import 'package:hive_ce/hive.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/codec_helpers.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';
import 'package:himmah/features/habits/domain/entities/habit_frequency.dart';

part 'habit_dto.g.dart';

/// Data-layer model for [Habit]. Pattern and envelope: see `GoalDto`.
@JsonSerializable()
class HabitDto {
  /// Creates the DTO.
  const HabitDto({
    required this.id,
    required this.title,
    required this.description,
    required this.goalId,
    required this.frequency,
    required this.targetPerPeriod,
    required this.preferredWeekdays,
    required this.lifecycle,
    required this.shareScope,
    required this.sharedWith,
    required this.tagIds,
    required this.colorHex,
    required this.icon,
    required this.difficulty,
    required this.energyLevel,
    required this.estimatedDurationSeconds,
    required this.searchKeywords,
    required this.metadata,
    required this.v,
    required this.createdAt,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.deletedAt,
  });

  /// Firestore/JSON decoder (generated).
  factory HabitDto.fromJson(Map<String, dynamic> json) =>
      _$HabitDtoFromJson(json);

  /// Maps the domain aggregate into its storage shape.
  factory HabitDto.fromDomain(Habit habit) => HabitDto(
        id: habit.id,
        title: habit.title,
        description: habit.description,
        goalId: habit.goalId,
        frequency: habit.frequency.name,
        targetPerPeriod: habit.targetPerPeriod,
        preferredWeekdays: habit.preferredWeekdays.toList()..sort(),
        lifecycle: habit.lifecycle.name,
        shareScope: habit.shareScope.name,
        sharedWith: habit.sharedWith,
        tagIds: habit.tagIds,
        colorHex: habit.colorHex,
        icon: habit.icon,
        difficulty: habit.difficulty?.name,
        energyLevel: habit.energyLevel?.name,
        estimatedDurationSeconds: habit.estimatedDuration?.inSeconds,
        searchKeywords: habit.searchKeywords,
        metadata: habit.metadata,
        v: habit.meta.version,
        createdAt: habit.meta.createdAt.toIso8601String(),
        clientUpdatedAt: habit.meta.updatedAt.toIso8601String(),
        serverUpdatedAt: habit.meta.serverUpdatedAt?.toIso8601String(),
        deletedAt: habit.meta.deletedAt?.toIso8601String(),
      );

  /// UUIDv7 identity.
  final String id;

  /// Habit title.
  final String title;

  /// Optional description.
  final String description;

  /// Optional linked goal.
  final String? goalId;

  /// [HabitFrequency] as a `name` string.
  final String frequency;

  /// Quota per period.
  final int targetPerPeriod;

  /// ISO weekday hints, sorted.
  final List<int> preferredWeekdays;

  /// [Lifecycle] as a `name` string.
  final String lifecycle;

  /// [ShareScope] as a `name` string. High-stakes sync field.
  final String shareScope;

  /// High-stakes sync field.
  final List<String> sharedWith;

  /// Tag references.
  final List<String> tagIds;

  /// Optional color token.
  final String? colorHex;

  /// Optional icon token.
  final String? icon;

  /// [Difficulty] as a `name` string, nullable.
  final String? difficulty;

  /// [EnergyLevel] as a `name` string, nullable.
  final String? energyLevel;

  /// Estimated duration in whole seconds, nullable.
  final int? estimatedDurationSeconds;

  /// Search terms/synonyms.
  final List<String> searchKeywords;

  /// Schemaless extension point.
  final Map<String, dynamic> metadata;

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
  Map<String, dynamic> toJson() => _$HabitDtoToJson(this);

  /// Maps back to the domain aggregate.
  Habit toDomain() => Habit(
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
        goalId: goalId,
        frequency: HabitFrequency.values.byName(frequency),
        targetPerPeriod: targetPerPeriod,
        preferredWeekdays: preferredWeekdays.toSet(),
        lifecycle: Lifecycle.values.byName(lifecycle),
        shareScope: ShareScope.values.byName(shareScope),
        sharedWith: sharedWith,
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
        metadata: metadata,
      );
}

/// Hand-written Hive adapter (typeId `HiveTypeIds.habit`).
/// Field-index law: append-only; current allocation 0–21.
class HabitDtoAdapter extends TypeAdapter<HabitDto> {
  @override
  final int typeId = HiveTypeIds.habit;

  @override
  HabitDto read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return HabitDto(
      id: fields[0] as String,
      title: fields[1] as String,
      description: fields[2] as String? ?? '',
      goalId: fields[3] as String?,
      frequency: fields[4] as String,
      targetPerPeriod: fields[5] as int? ?? 1,
      preferredWeekdays: (fields[6] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic e) => e as int)
          .toList(growable: false),
      lifecycle: fields[7] as String,
      shareScope: fields[8] as String,
      sharedWith: stringList(fields[9] as List<dynamic>?),
      tagIds: stringList(fields[10] as List<dynamic>?),
      colorHex: fields[11] as String?,
      icon: fields[12] as String?,
      difficulty: fields[13] as String?,
      energyLevel: fields[14] as String?,
      estimatedDurationSeconds: fields[15] as int?,
      searchKeywords: stringList(fields[16] as List<dynamic>?),
      metadata: fields[17] == null
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(fields[17] as Map),
      v: fields[18] as int? ?? 1,
      createdAt: fields[19] as String,
      clientUpdatedAt: fields[20] as String,
      serverUpdatedAt: fields[21] as String?,
      deletedAt: fields[22] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, HabitDto obj) {
    writer
      ..writeByte(23)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.goalId)
      ..writeByte(4)
      ..write(obj.frequency)
      ..writeByte(5)
      ..write(obj.targetPerPeriod)
      ..writeByte(6)
      ..write(obj.preferredWeekdays)
      ..writeByte(7)
      ..write(obj.lifecycle)
      ..writeByte(8)
      ..write(obj.shareScope)
      ..writeByte(9)
      ..write(obj.sharedWith)
      ..writeByte(10)
      ..write(obj.tagIds)
      ..writeByte(11)
      ..write(obj.colorHex)
      ..writeByte(12)
      ..write(obj.icon)
      ..writeByte(13)
      ..write(obj.difficulty)
      ..writeByte(14)
      ..write(obj.energyLevel)
      ..writeByte(15)
      ..write(obj.estimatedDurationSeconds)
      ..writeByte(16)
      ..write(obj.searchKeywords)
      ..writeByte(17)
      ..write(obj.metadata)
      ..writeByte(18)
      ..write(obj.v)
      ..writeByte(19)
      ..write(obj.createdAt)
      ..writeByte(20)
      ..write(obj.clientUpdatedAt)
      ..writeByte(21)
      ..write(obj.serverUpdatedAt)
      ..writeByte(22)
      ..write(obj.deletedAt);
  }
}
