import 'package:hive_ce/hive.dart';

import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/storage/box_streams.dart';
import 'package:himmah/core/sync/sync_delta.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/habits/data/models/habit_log_dto.dart';
import 'package:himmah/features/habits/domain/entities/habit_log.dart';
import 'package:himmah/features/habits/domain/repositories/habit_log_repository.dart';

/// Hive-backed, local-first [HabitLogRepository] over the lazy history
/// box. Conventions: see `GoalRepository` (goals feature).
class HabitLogRepositoryImpl implements HabitLogRepository {
  /// Creates the repository over the user's opened stores.
  HabitLogRepositoryImpl({
    required LazyBox<HabitLogDto> box,
    required SyncQueue syncQueue,
    required IdGenerator idGenerator,
  })  : _box = box,
        _queue = syncQueue,
        _ids = idGenerator;

  final LazyBox<HabitLogDto> _box;
  final SyncQueue _queue;
  final IdGenerator _ids;

  @override
  Stream<List<HabitLog>> watchLogsForHabit(
    String habitId, {
    required LocalDate from,
    required LocalDate to,
  }) {
    final fromIso = from.isoString;
    final toIso = to.isoString;
    return watchLazyBoxValues(_box)
        .map(
          (dtos) => dtos
              .where(
                (d) =>
                    d.habitId == habitId &&
                    d.deletedAt == null &&
                    d.localDate.compareTo(fromIso) >= 0 &&
                    d.localDate.compareTo(toIso) <= 0,
              )
              .map((d) => d.toDomain())
              .toList()
            ..sort((a, b) => a.localDate.compareTo(b.localDate)),
        )
        .mapErrorsToFailures();
  }

  @override
  Stream<List<HabitLog>> watchLogsOn(LocalDate date) {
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
  FutureResult<List<HabitLog>> getLogsInRange(
    LocalDate from,
    LocalDate to,
  ) =>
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
  FutureResult<HabitLog> upsert(HabitLog log) => Result.guard(() async {
        final dto = HabitLogDto.fromDomain(log);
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
          throw StorageException('habit log not found: $logId');
        }
        final entity = existing.toDomain();
        final dto = HabitLogDto.fromDomain(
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
      entityType: SyncEntityType.habitLog,
      entityId: id,
      previous: previous,
      next: next,
    );
    if (op != null) {
      await _queue.enqueue(op);
    }
  }
}
