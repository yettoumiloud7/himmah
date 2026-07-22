import 'package:hive_ce/hive.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';

part 'goal_log_dto.g.dart';

/// Data-layer model for [GoalLog]. Pattern and envelope: see `GoalDto`.
@JsonSerializable()
class GoalLogDto {
  /// Creates the DTO.
  const GoalLogDto({
    required this.id,
    required this.goalId,
    required this.localDate,
    required this.status,
    required this.completionPct,
    required this.skipReason,
    required this.measuredValue,
    required this.loggedAt,
    required this.v,
    required this.createdAt,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.deletedAt,
  });

  /// Firestore/JSON decoder (generated).
  factory GoalLogDto.fromJson(Map<String, dynamic> json) =>
      _$GoalLogDtoFromJson(json);

  /// Maps the domain fact into its storage shape.
  factory GoalLogDto.fromDomain(GoalLog log) => GoalLogDto(
        id: log.id,
        goalId: log.goalId,
        localDate: log.localDate.isoString,
        status: log.status.name,
        completionPct: log.completionPct,
        skipReason: log.skipReason,
        measuredValue: log.measuredValue,
        loggedAt: log.loggedAt.toIso8601String(),
        v: log.meta.version,
        createdAt: log.meta.createdAt.toIso8601String(),
        clientUpdatedAt: log.meta.updatedAt.toIso8601String(),
        serverUpdatedAt: log.meta.serverUpdatedAt?.toIso8601String(),
        deletedAt: log.meta.deletedAt?.toIso8601String(),
      );

  /// UUIDv7 identity.
  final String id;

  /// Owning goal id.
  final String goalId;

  /// `yyyy-MM-dd` bucketing key (queried; see index table §2.5).
  final String localDate;

  /// [CompletionStatus] as a `name` string.
  final String status;

  /// Bound to [status] by domain invariant.
  final int completionPct;

  /// Skip reason (skipped logs only).
  final String? skipReason;

  /// Per-day measured fact (metric goals).
  final double? measuredValue;

  /// Logging instant, ISO-8601 UTC (non-envelope — stored as string by
  /// design; `localDate` is the query key).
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
  Map<String, dynamic> toJson() => _$GoalLogDtoToJson(this);

  /// Maps back to the domain fact.
  GoalLog toDomain() => GoalLog(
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
        goalId: goalId,
        localDate: LocalDate.parse(localDate),
        status: CompletionStatus.values.byName(status),
        completionPct: completionPct,
        skipReason: skipReason,
        measuredValue: measuredValue,
        loggedAt: DateTime.parse(loggedAt),
      );
}

/// Hand-written Hive adapter (typeId `HiveTypeIds.goalLog`).
/// Field-index law: append-only; current allocation 0–12.
class GoalLogDtoAdapter extends TypeAdapter<GoalLogDto> {
  @override
  final int typeId = HiveTypeIds.goalLog;

  @override
  GoalLogDto read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return GoalLogDto(
      id: fields[0] as String,
      goalId: fields[1] as String,
      localDate: fields[2] as String,
      status: fields[3] as String,
      completionPct: fields[4] as int? ?? 100,
      skipReason: fields[5] as String?,
      measuredValue: (fields[6] as num?)?.toDouble(),
      loggedAt: fields[7] as String,
      v: fields[8] as int? ?? 1,
      createdAt: fields[9] as String,
      clientUpdatedAt: fields[10] as String,
      serverUpdatedAt: fields[11] as String?,
      deletedAt: fields[12] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, GoalLogDto obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.goalId)
      ..writeByte(2)
      ..write(obj.localDate)
      ..writeByte(3)
      ..write(obj.status)
      ..writeByte(4)
      ..write(obj.completionPct)
      ..writeByte(5)
      ..write(obj.skipReason)
      ..writeByte(6)
      ..write(obj.measuredValue)
      ..writeByte(7)
      ..write(obj.loggedAt)
      ..writeByte(8)
      ..write(obj.v)
      ..writeByte(9)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.clientUpdatedAt)
      ..writeByte(11)
      ..write(obj.serverUpdatedAt)
      ..writeByte(12)
      ..write(obj.deletedAt);
  }
}
