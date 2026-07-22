import 'package:hive_ce/hive.dart';

import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/sync/remote_sync_gateway.dart';
import 'package:himmah/core/sync/sync_entity_registry.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';

/// The offline-first synchronization engine (Database Architecture §2.9):
/// drains the delta queue with merge writes (**push**) and applies
/// checkpoint sweeps (**pull**) with echo-suppression and
/// pending-local-wins protection.
///
/// Deliberately mechanism-only: *when* to run (connectivity changes, app
/// lifecycle, periodic timers, real-time listeners) is the scheduler's
/// job — a later M0/M8 task wires `connectivity_plus` to these two calls.
/// Both entry points are idempotent and safe to invoke repeatedly.
class SyncEngine {
  /// Creates the engine over its collaborators.
  SyncEngine({
    required SyncQueue queue,
    required RemoteSyncGateway gateway,
    required SyncEntityRegistry registry,
    required Box<String> syncStateBox,
    required String deviceId,
    this.maxAttempts = 5,
    this.pullBatchSize = 200,
  })  : _queue = queue,
        _gateway = gateway,
        _registry = registry,
        _syncState = syncStateBox,
        _deviceId = deviceId;

  final SyncQueue _queue;
  final RemoteSyncGateway _gateway;
  final SyncEntityRegistry _registry;
  final Box<String> _syncState;
  final String _deviceId;

  /// Attempt cap before an op rests as `error` awaiting the next cycle
  /// with fresh connectivity (backoff timing is the scheduler's concern).
  final int maxAttempts;

  /// Documents per sweep page.
  final int pullBatchSize;

  static String _checkpointKey(String entityType) =>
      'checkpoint:$entityType';

  /// Drains the queue oldest-first with merge writes. Returns the number
  /// of ops pushed; stops early on connectivity failure (the rest of the
  /// queue would fail identically).
  FutureResult<int> pushPending() => Result.guard(_pushPending);

  Future<int> _pushPending() async {
    var pushed = 0;
    for (final op in _queue.snapshotOrdered()) {
      if (op.status == SyncOpStatus.conflict || op.attempts >= maxAttempts) {
        continue;
      }
      final config = _registry.configFor(op.entityType);
      final path = config.documentPath(op.entityId, op.parentId);
      try {
        await _queue.markInFlight(op);

        // High-stakes guard (Database Architecture §2.9.3): a diverged
        // server timestamp on protected fields aborts the silent merge.
        final touchesHighStakes =
            op.changedFields.keys.any(config.highStakesFields.contains);
        if (touchesHighStakes && op.baseServerUpdatedAt != null) {
          final remote = await _gateway.fetchDocument(path);
          final remoteIso = remote?.serverUpdatedAtIso;
          if (remoteIso != null && remoteIso != op.baseServerUpdatedAt) {
            await _queue.fail(
              op,
              'high-stakes conflict: based on ${op.baseServerUpdatedAt}, '
              'server at $remoteIso',
              conflict: true,
            );
            continue;
          }
        }

        final payload = Map<String, dynamic>.from(op.changedFields)
          ..remove('updatedAt')
          ..['by'] = _deviceId;
        await _gateway.setMerged(documentPath: path, data: payload);

        // Advisory sync indicator: approximate serverUpdatedAt with the
        // pushed clientUpdatedAt; the next sweep/listener delivers the
        // authoritative server value (documented in SyncMeta.isSynced).
        final local = await config.readLocalJson(op.entityId);
        if (local != null) {
          final approx = op.changedFields['clientUpdatedAt'] as String? ??
              local['clientUpdatedAt'] as String?;
          await config.writeLocalJson(
            op.entityId,
            <String, dynamic>{...local, 'updatedAt': approx},
          );
        }
        await _queue.complete(op);
        pushed++;
      } catch (error, stackTrace) {
        final failure = mapExceptionToFailure(error, stackTrace);
        await _queue.fail(op, failure.message);
        if (failure is NetworkFailure) {
          break;
        }
      }
    }
    return pushed;
  }

  /// Runs a checkpoint sweep over every sweepable collection (Database
  /// Architecture §2.9.4). Returns the number of remote changes applied
  /// locally.
  FutureResult<int> pullAll() => Result.guard(_pullAll);

  Future<int> _pullAll() async {
    var applied = 0;
    for (final config in _registry.sweepable) {
      applied += await _pullCollection(config);
    }
    return applied;
  }

  Future<int> _pullCollection(SyncEntityConfig config) async {
    var applied = 0;
    final key = _checkpointKey(config.entityType);
    var since = _syncState.get(key);
    while (true) {
      final docs = await _gateway.fetchUpdatedSince(
        collectionPath: config.collectionPath!,
        sinceIso: since,
        limit: pullBatchSize,
      );
      if (docs.isEmpty) {
        break;
      }
      var maxIso = since;
      for (final doc in docs) {
        final iso = doc.serverUpdatedAtIso;
        if (iso != null && (maxIso == null || iso.compareTo(maxIso) > 0)) {
          maxIso = iso;
        }
        if (doc.writerDeviceId == _deviceId) {
          continue; // echo-suppression (Database Architecture §2.2)
        }
        await _applyRemote(config, doc);
        applied++;
      }
      // Checkpoint advances only after the full page applied (§2.9.4).
      if (maxIso != null && maxIso != since) {
        await _syncState.put(key, maxIso);
        since = maxIso;
      }
      if (docs.length < pullBatchSize) {
        break;
      }
    }
    return applied;
  }

  Future<void> _applyRemote(
    SyncEntityConfig config,
    RemoteDocument doc,
  ) async {
    // Pending local edits win per-field: their fields are protected from
    // the incoming overlay and will push on the next drain (§2.9.4).
    final pending = _queue.operationFor(config.entityType, doc.id);
    final protected = pending?.changedFields.keys.toSet() ?? const <String>{};
    final local = await config.readLocalJson(doc.id);
    final merged = <String, dynamic>{...?local};
    final incoming = Map<String, dynamic>.from(doc.data)..remove('by');
    for (final entry in incoming.entries) {
      if (protected.contains(entry.key)) {
        continue;
      }
      merged[entry.key] = entry.value;
    }
    await config.writeLocalJson(doc.id, merged);
  }
}
