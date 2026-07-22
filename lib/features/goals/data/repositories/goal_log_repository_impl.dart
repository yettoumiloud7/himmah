import 'package:hive_ce/hive.dart';

import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/storage/box_streams.dart';
import 'package:himmah/core/sync/sync_delta.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/repositories/goal_log_repository.dart';

/// Hive-backed, local-first [GoalLogRepository] over the lazy history box
/// (memory-flat law, Database Architecture §2.7). Conventions: see
/// `GoalRepository`.
class GoalLogRepositoryImpl implements GoalLogRepository {
  /// Creates the repository over the user's opened stores.
  GoalLogRepositoryImpl({
    required LazyBox<GoalLogDto> box,
    required SyncQueue syncQueue,
    required IdGenerator idGenerator,
  })  : _box = box,
        _queue = syncQueue,
        _ids = idGenerator;

  final LazyBox<GoalLogDto> _box;
  final SyncQueue _queue;
  final IdGenerator _ids;

  @override
  Stream<List<GoalLog>> watchLogsForGoal(String goalId, {int? limit}) =>
      watchLazyBoxValues(_box)
          .map((dtos) {
            final logs = dtos
                .where((d) => d.goalId == goalId && d.deletedAt == null)
                .map((d) => d.toDomain())
                .toList()
              ..sort(_newestFirst);
            return limit == null || logs.length <= limit
                ? logs
                : logs.sublist(0, limit);
          })
          .mapErrorsToFailures();

  @override
  Stream<List<GoalLog>> watchLogsOn(LocalDate date) {
    final iso = date.isoString;
    return watchLazyBoxValues(_box)
        .map(
          (dtos) => dtos
              .where((d) => d.localDate == iso && d.deletedAt == null)
              .map((d) => d.toDomain())
              .toList(growable: false),
        )
        .mapErrorsToFailures();
  }

  @override
  FutureResult<List<GoalLog>> getLogsInRange(LocalDate from, LocalDate to) =>
      Result.guard(() async {
        final fromIso = from.isoString;
        final toIso = to.isoString;
        final dtos = await readAllLazy(_box);
        final logs = dtos
            .where(
              (d) =>
                  d.deletedAt == null &&
                  d.localDate.compareTo(fromIso) >= 0 &&
                  d.localDate.compareTo(toIso) <= 0,
            )
            .map((d) => d.toDomain())
            .toList()
          ..sort((a, b) => a.localDate.compareTo(b.localDate));
        return logs;
      });

  @override
  FutureResult<GoalLog> upsert(GoalLog log) => Result.guard(() async {
        final dto = GoalLogDto.fromDomain(log);
        final previous = (await _box.get(log.id))?.toJson();
        await _box.put(log.id, dto);
        await _enqueue(previous: previous, next: dto.toJson(), id: log.id);
        return log;
      });

  @override
  FutureResult<void> softDelete(
    String logId, {
    required DateTime deletedAt,
  }) =>
      Result.guard(() async {
        final existing = await _box.get(logId);
        if (existing == null || existing.deletedAt != null) {
          throw StorageException('goal log not found: $logId');
        }
        final entity = existing.toDomain();
        final dto = GoalLogDto.fromDomain(
          entity.copyWith(meta: entity.meta.tombstone(deletedAt)),
        );
        await _box.put(logId, dto);
        await _enqueue(
          previous: existing.toJson(),
          next: dto.toJson(),
          id: logId,
        );
      });

  Future<void> _enqueue({
    required Map<String, dynamic>? previous,
    required Map<String, dynamic> next,
    required String id,
  }) async {
    final op = buildSyncOperation(
      opId: _ids.newId(),
      entityType: SyncEntityType.goalLog,
      entityId: id,
      previous: previous,
      next: next,
    );
    if (op != null) {
      await _queue.enqueue(op);
    }
  }

  static int _newestFirst(GoalLog a, GoalLog b) {
    final byDate = b.localDate.compareTo(a.localDate);
    return byDate != 0 ? byDate : b.loggedAt.compareTo(a.loggedAt);
  }
}
