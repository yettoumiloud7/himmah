import 'package:hive_ce/hive.dart';

import 'package:himmah/core/sync/sync_operation.dart';

/// The persisted offline delta queue (Database Architecture §2.9.2;
/// System Architecture Decision 5) — a thin, disciplined wrapper over the
/// per-user `sync_queue` box.
///
/// Invariant: **one operation per entity** ([SyncOperation.queueKey]);
/// [enqueue] coalesces newer edits into the existing entry.
class SyncQueue {
  /// Creates the queue over its opened box.
  SyncQueue(this._box);

  final Box<SyncOperation> _box;

  /// Enqueues [op], coalescing with any existing op for the same entity.
  /// A `create`+`delete` annihilation removes the entry entirely.
  Future<void> enqueue(SyncOperation op) async {
    final existing = _box.get(op.queueKey);
    if (existing == null) {
      await _box.put(op.queueKey, op);
      return;
    }
    final merged = SyncOperation.coalesce(existing, op);
    if (merged == null) {
      await _box.delete(op.queueKey);
    } else {
      await _box.put(op.queueKey, merged);
    }
  }

  /// All operations in FIFO order ([SyncOperation.enqueuedAt] — ISO
  /// strings sort chronologically).
  List<SyncOperation> snapshotOrdered() {
    final ops = _box.values.toList(growable: false)
      ..sort((a, b) => a.enqueuedAt.compareTo(b.enqueuedAt));
    return ops;
  }

  /// The pending op for one entity, if any (pull protection reads this).
  SyncOperation? operationFor(String entityType, String entityId) =>
      _box.get(SyncOperation.key(entityType, entityId));

  /// Marks [op] as in flight.
  Future<void> markInFlight(SyncOperation op) =>
      _box.put(op.queueKey, op.copyWith(status: SyncOpStatus.inFlight));

  /// Removes a successfully pushed op.
  Future<void> complete(SyncOperation op) => _box.delete(op.queueKey);

  /// Records a failed attempt; [conflict] holds the op for user
  /// resolution instead of retrying.
  Future<void> fail(
    SyncOperation op,
    String message, {
    bool conflict = false,
  }) =>
      _box.put(
        op.queueKey,
        op.copyWith(
          attempts: op.attempts + 1,
          status: conflict ? SyncOpStatus.conflict : SyncOpStatus.error,
          lastError: message,
        ),
      );

  /// Number of queued operations (the sync-status indicator's source;
  /// non-zero blocks sign-out per Database Architecture D5).
  int get length => _box.length;

  /// Live count of queued operations.
  Stream<int> watchCount() async* {
    yield _box.length;
    await for (final _ in _box.watch()) {
      yield _box.length;
    }
  }
}
