import 'package:hive_ce/hive.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/habits/domain/entities/habit_log.dart';

part 'habit_log_dto.g.dart';

/// Data-layer model for [HabitLog]. Pattern and envelope: see `GoalDto`.
@JsonSerializable()
class HabitLogDto {
  /// Creates the DTO.
  const HabitLogDto({
    required this.id,
    required this.habitId,
    required this.localDate,
    required this.status,
    required this.completionPct,
    required this.skipReason,
    required this.loggedAt,
    required this.v,
    required this.createdAt,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.deletedAt,
  });

  /// Firestore/JSON decoder (generated).
  factory HabitLogDto.fromJson(Map<String, dynamic> json) =>
      _$HabitLogDtoFromJson(json);

  /// Maps the domain fact into its storage shape.
  factory HabitLogDto.fromDomain(HabitLog log) => HabitLogDto(
        id: log.id,
        habitId: log.habitId,
        localDate: log.localDate.isoString,
        status: log.status.name,
        completionPct: log.completionPct,
        skipReason: log.skipReason,
        loggedAt: log.loggedAt.toIso8601String(),
        v: log.meta.version,
        createdAt: log.meta.createdAt.toIso8601String(),
        clientUpdatedAt: log.meta.updatedAt.toIso8601String(),
        serverUpdatedAt: log.meta.serverUpdatedAt?.toIso8601String(),
        deletedAt: log.meta.deletedAt?.toIso8601String(),
      );

  /// UUIDv7 identity.
  final String id;

  /// Owning habit id.
  final String habitId;

  /// `yyyy-MM-dd` bucketing key.
  final String localDate;

  /// [CompletionStatus] as a `name` string.
  final String status;

  /// Bound to [status] by domain invariant.
  final int completionPct;

  /// Skip reason (skipped logs only).
  final String? skipReason;

  /// Logging instant, ISO-8601 UTC.
  final String loggedAt;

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
  Map<String, dynamic> toJson() => _$HabitLogDtoToJson(this);

  /// Maps back to the domain fact.
  HabitLog toDomain() => HabitLog(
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
        habitId: habitId,
        localDate: LocalDate.parse(localDate),
        status: CompletionStatus.values.byName(status),
        completionPct: completionPct,
        skipReason: skipReason,
        loggedAt: DateTime.parse(loggedAt),
      );
}

/// Hand-written Hive adapter (typeId `HiveTypeIds.habitLog`).
/// Field-index law: append-only; current allocation 0–11.
class HabitLogDtoAdapter extends TypeAdapter<HabitLogDto> {
  @override
  final int typeId = HiveTypeIds.habitLog;

  @override
  HabitLogDto read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return HabitLogDto(
      id: fields[0] as String,
      habitId: fields[1] as String,
      localDate: fields[2] as String,
      status: fields[3] as String,
      completionPct: fields[4] as int? ?? 100,
      skipReason: fields[5] as String?,
      loggedAt: fields[6] as String,
      v: fields[7] as int? ?? 1,
      createdAt: fields[8] as String,
      clientUpdatedAt: fields[9] as String,
      serverUpdatedAt: fields[10] as String?,
      deletedAt: fields[11] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, HabitLogDto obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.habitId)
      ..writeByte(2)
      ..write(obj.localDate)
      ..writeByte(3)
      ..write(obj.status)
      ..writeByte(4)
      ..write(obj.completionPct)
      ..writeByte(5)
      ..write(obj.skipReason)
      ..writeByte(6)
      ..write(obj.loggedAt)
      ..writeByte(7)
      ..write(obj.v)
      ..writeByte(8)
      ..write(obj.createdAt)
      ..writeByte(9)
      ..write(obj.clientUpdatedAt)
      ..writeByte(10)
      ..write(obj.serverUpdatedAt)
      ..writeByte(11)
      ..write(obj.deletedAt);
  }
}
