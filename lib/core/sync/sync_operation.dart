import 'package:hive_ce/hive.dart';

import 'package:himmah/core/constants/hive_type_ids.dart';

/// Entity-type discriminators used in sync operations and the entity
/// registry. Strings (not an enum) so features can register types without
/// touching core — the registry validates membership at runtime.
abstract final class SyncEntityType {
  /// `users/{uid}/goals`.
  static const String goal = 'goal';

  /// `users/{uid}/goal_logs`.
  static const String goalLog = 'goal_log';

  /// `users/{uid}/goals/{goalId}/comments` (subcollection — ops carry
  /// `parentId`).
  static const String goalComment = 'goal_comment';

  /// `users/{uid}/goal_templates`.
  static const String goalTemplate = 'goal_template';

  /// `users/{uid}/habits`.
  static const String habit = 'habit';

  /// `users/{uid}/habit_logs`.
  static const String habitLog = 'habit_log';
}

/// What a queued operation does remotely.
enum SyncOpType {
  /// First push of a new entity (full document).
  create,

  /// Field-delta merge onto an existing document.
  update,

  /// Tombstone propagation (`deletedAt` set) — still a merge write.
  delete,
}

/// Queue lifecycle of an operation.
enum SyncOpStatus {
  /// Waiting to be pushed.
  pending,

  /// Currently being pushed.
  inFlight,

  /// Push failed; retried until the attempt cap.
  error,

  /// High-stakes conflict detected (Database Architecture §2.9.3) —
  /// held for user resolution (M7's prompt flow); never auto-retried.
  conflict,
}

/// One persisted entry in the offline delta queue (Database Architecture
/// §2.9.2; Hive typeId `HiveTypeIds.syncOperation`).
///
/// The queue holds **at most one operation per entity** — newer edits
/// coalesce into the existing op via [coalesce], which is what bounds
/// queue growth under rapid taps and keeps pushes cheap.
class SyncOperation {
  /// Creates a queue entry.
  const SyncOperation({
    required this.opId,
    required this.entityType,
    required this.entityId,
    required this.opType,
    required this.changedFields,
    required this.enqueuedAt,
    this.parentId,
    this.baseServerUpdatedAt,
    this.attempts = 0,
    this.status = SyncOpStatus.pending,
    this.lastError,
  });

  /// UUIDv7 identity of this queue entry.
  final String opId;

  /// One of [SyncEntityType].
  final String entityType;

  /// The entity's id (document id remotely).
  final String entityId;

  /// Subcollection parent (e.g. a comment's goal id), when applicable.
  final String? parentId;

  /// What this op does remotely.
  final SyncOpType opType;

  /// The field delta to merge-write (full JSON minus the server-owned
  /// `updatedAt` for creates).
  final Map<String, dynamic> changedFields;

  /// The server `updatedAt` (ISO) this edit was based on — the
  /// divergence point used by the high-stakes guard. Null for creates
  /// and never-synced entities.
  final String? baseServerUpdatedAt;

  /// ISO instant used for FIFO ordering (the edit's `clientUpdatedAt`).
  final String enqueuedAt;

  /// Failed push attempts so far.
  final int attempts;

  /// Queue lifecycle state.
  final SyncOpStatus status;

  /// Developer-facing message of the last failure.
  final String? lastError;

  /// Queue key — one op per entity.
  String get queueKey => key(entityType, entityId);

  /// Builds the queue key for ([entityType], [entityId]).
  static String key(String entityType, String entityId) =>
      '$entityType:$entityId';

  /// Copy with targeted mutations (queue transitions + coalescing).
  SyncOperation copyWith({
    SyncOpType? opType,
    Map<String, dynamic>? changedFields,
    int? attempts,
    SyncOpStatus? status,
    String? lastError,
    bool clearError = false,
  }) =>
      SyncOperation(
        opId: opId,
        entityType: entityType,
        entityId: entityId,
        parentId: parentId,
        opType: opType ?? this.opType,
        changedFields: changedFields ?? this.changedFields,
        baseServerUpdatedAt: baseServerUpdatedAt,
        enqueuedAt: enqueuedAt,
        attempts: attempts ?? this.attempts,
        status: status ?? this.status,
        lastError: clearError ? null : (lastError ?? this.lastError),
      );

  /// Folds a [newer] operation for the same entity into [older].
  ///
  /// Rules (Database Architecture §2.9.2):
  /// - `create` then `delete` → the entity never reached the server:
  ///   **annihilate** (returns `null`, the queue entry is removed).
  /// - `create` then anything else → stays a `create` (full document),
  ///   newer fields over older.
  /// - otherwise → newer's type wins (`delete` supersedes `update`),
  ///   fields merged newer-over-older.
  ///
  /// The older op keeps its `opId`, FIFO position ([enqueuedAt]) and
  /// [baseServerUpdatedAt] (the true divergence point); attempts and
  /// errors reset — the payload changed.
  static SyncOperation? coalesce(SyncOperation older, SyncOperation newer) {
    assert(
      older.queueKey == newer.queueKey,
      'coalesce is only defined for the same entity',
    );
    if (older.opType == SyncOpType.create &&
        newer.opType == SyncOpType.delete) {
      return null;
    }
    final type = older.opType == SyncOpType.create
        ? SyncOpType.create
        : newer.opType;
    return older.copyWith(
      opType: type,
      changedFields: <String, dynamic>{
        ...older.changedFields,
        ...newer.changedFields,
      },
      attempts: 0,
      status: SyncOpStatus.pending,
      clearError: true,
    );
  }
}

/// Hand-written Hive adapter (typeId `HiveTypeIds.syncOperation`).
/// Field-index law: append-only; current allocation 0–10. The enum
/// fields persist as `name` strings (typeIds 1–2 remain reserved).
class SyncOperationAdapter extends TypeAdapter<SyncOperation> {
  @override
  final int typeId = HiveTypeIds.syncOperation;

  @override
  SyncOperation read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return SyncOperation(
      opId: fields[0] as String,
      entityType: fields[1] as String,
      entityId: fields[2] as String,
      parentId: fields[3] as String?,
      opType: SyncOpType.values.byName(fields[4] as String),
      changedFields: Map<String, dynamic>.from(fields[5] as Map),
      baseServerUpdatedAt: fields[6] as String?,
      enqueuedAt: fields[7] as String,
      attempts: fields[8] as int? ?? 0,
      status: SyncOpStatus.values.byName(fields[9] as String),
      lastError: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, SyncOperation obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.opId)
      ..writeByte(1)
      ..write(obj.entityType)
      ..writeByte(2)
      ..write(obj.entityId)
      ..writeByte(3)
      ..write(obj.parentId)
      ..writeByte(4)
      ..write(obj.opType.name)
      ..writeByte(5)
      ..write(obj.changedFields)
      ..writeByte(6)
      ..write(obj.baseServerUpdatedAt)
      ..writeByte(7)
      ..write(obj.enqueuedAt)
      ..writeByte(8)
      ..write(obj.attempts)
      ..writeByte(9)
      ..write(obj.status.name)
      ..writeByte(10)
      ..write(obj.lastError);
  }
}
