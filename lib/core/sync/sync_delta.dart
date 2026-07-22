/// Builds queue operations from DTO JSON snapshots — the single place the
/// per-field-LWW delta rule lives (Database Architecture §2.9.3).
library;

import 'package:collection/collection.dart';

import 'package:himmah/core/sync/sync_operation.dart';


const DeepCollectionEquality _deepEquals = DeepCollectionEquality();

/// The server-owned envelope key — never pushed by clients.
const String serverUpdatedAtKey = 'updatedAt';

/// Computes the field delta between two DTO JSON snapshots.
///
/// - [previous] `null` (create): the full document minus the server-owned
///   `updatedAt`.
/// - otherwise: top-level fields whose values changed (deep equality —
///   nested value-object maps change wholesale, which *is* the document's
///   field granularity).
Map<String, dynamic> diffForSync({
  required Map<String, dynamic>? previous,
  required Map<String, dynamic> next,
}) {
  if (previous == null) {
    return Map<String, dynamic>.from(next)..remove(serverUpdatedAtKey);
  }
  final changed = <String, dynamic>{};
  for (final entry in next.entries) {
    if (entry.key == serverUpdatedAtKey) {
      continue;
    }
    if (!_deepEquals.equals(previous[entry.key], entry.value)) {
      changed[entry.key] = entry.value;
    }
  }
  return changed;
}

/// Builds the queue operation for an upsert/soft-delete, or `null` when
/// nothing actually changed (no-op writes never reach the queue).
///
/// Op type derivation: no [previous] → `create`; `deletedAt` transitioning
/// null→set → `delete`; otherwise `update`. FIFO position and the
/// high-stakes base come from the snapshots themselves — repositories
/// never read clocks.
SyncOperation? buildSyncOperation({
  required String opId,
  required String entityType,
  required String entityId,
  String? parentId,
  required Map<String, dynamic>? previous,
  required Map<String, dynamic> next,
}) {
  final changed = diffForSync(previous: previous, next: next);
  if (changed.isEmpty) {
    return null;
  }
  final wasDeleted = previous?['deletedAt'] != null;
  final isDeleted = next['deletedAt'] != null;
  final opType = previous == null
      ? SyncOpType.create
      : (isDeleted && !wasDeleted ? SyncOpType.delete : SyncOpType.update);
  return SyncOperation(
    opId: opId,
    entityType: entityType,
    entityId: entityId,
    parentId: parentId,
    opType: opType,
    changedFields: changed,
    baseServerUpdatedAt: previous?[serverUpdatedAtKey] as String?,
    enqueuedAt: next['clientUpdatedAt'] as String,
  );
}
