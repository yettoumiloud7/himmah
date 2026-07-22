import 'package:hive_ce/hive.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/features/goals/domain/entities/goal_comment.dart';

part 'goal_comment_dto.g.dart';

/// Data-layer model for [GoalComment]. Pattern and envelope: see
/// `GoalDto`. Lives in the goal's `comments` subcollection remotely —
/// the sync operation carries `parentId = goalId` for path building.
@JsonSerializable()
class GoalCommentDto {
  /// Creates the DTO.
  const GoalCommentDto({
    required this.id,
    required this.goalId,
    required this.authorUid,
    required this.body,
    required this.v,
    required this.createdAt,
    required this.clientUpdatedAt,
    required this.serverUpdatedAt,
    required this.deletedAt,
  });

  /// Firestore/JSON decoder (generated).
  factory GoalCommentDto.fromJson(Map<String, dynamic> json) =>
      _$GoalCommentDtoFromJson(json);

  /// Maps the domain entity into its storage shape.
  factory GoalCommentDto.fromDomain(GoalComment comment) => GoalCommentDto(
        id: comment.id,
        goalId: comment.goalId,
        authorUid: comment.authorUid,
        body: comment.body,
        v: comment.meta.version,
        createdAt: comment.meta.createdAt.toIso8601String(),
        clientUpdatedAt: comment.meta.updatedAt.toIso8601String(),
        serverUpdatedAt: comment.meta.serverUpdatedAt?.toIso8601String(),
        deletedAt: comment.meta.deletedAt?.toIso8601String(),
      );

  /// UUIDv7 identity.
  final String id;

  /// Owning goal id (subcollection parent).
  final String goalId;

  /// Comment author (owner or partner).
  final String authorUid;

  /// Comment text.
  final String body;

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
  Map<String, dynamic> toJson() => _$GoalCommentDtoToJson(this);

  /// Maps back to the domain entity.
  GoalComment toDomain() => GoalComment(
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
        authorUid: authorUid,
        body: body,
      );
}

/// Hand-written Hive adapter (typeId `HiveTypeIds.goalComment`).
/// Field-index law: append-only; current allocation 0–8.
class GoalCommentDtoAdapter extends TypeAdapter<GoalCommentDto> {
  @override
  final int typeId = HiveTypeIds.goalComment;

  @override
  GoalCommentDto read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return GoalCommentDto(
      id: fields[0] as String,
      goalId: fields[1] as String,
      authorUid: fields[2] as String,
      body: fields[3] as String,
      v: fields[4] as int? ?? 1,
      createdAt: fields[5] as String,
      clientUpdatedAt: fields[6] as String,
      serverUpdatedAt: fields[7] as String?,
      deletedAt: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, GoalCommentDto obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.goalId)
      ..writeByte(2)
      ..write(obj.authorUid)
      ..writeByte(3)
      ..write(obj.body)
      ..writeByte(4)
      ..write(obj.v)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.clientUpdatedAt)
      ..writeByte(7)
      ..write(obj.serverUpdatedAt)
      ..writeByte(8)
      ..write(obj.deletedAt);
  }
}
