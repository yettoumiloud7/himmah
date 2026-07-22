import 'package:hive_ce/hive.dart';

import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/storage/box_streams.dart';
import 'package:himmah/core/sync/sync_delta.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/features/habits/data/models/habit_dto.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';
import 'package:himmah/features/habits/domain/repositories/habit_repository.dart';

/// Hive-backed, local-first [HabitRepository]. Conventions: see
/// `GoalRepository` (goals feature).
class HabitRepositoryImpl implements HabitRepository {
  /// Creates the repository over the user's opened stores.
  HabitRepositoryImpl({
    required Box<HabitDto> box,
    required SyncQueue syncQueue,
    required IdGenerator idGenerator,
  })  : _box = box,
        _queue = syncQueue,
        _ids = idGenerator;

  final Box<HabitDto> _box;
  final SyncQueue _queue;
  final IdGenerator _ids;

  @override
  Stream<List<Habit>> watchActiveHabits() => watchBoxValues(_box)
      .map(
        (dtos) => dtos
            .where(
              (d) =>
                  d.deletedAt == null && d.lifecycle == Lifecycle.active.name,
            )
            .map((d) => d.toDomain())
            .toList()
          ..sort((a, b) => a.meta.createdAt.compareTo(b.meta.createdAt)),
      )
      .mapErrorsToFailures();

  @override
  Stream<Habit> watchHabit(String habitId) => watchBoxValues(_box)
      .expand<Habit>((dtos) {
        for (final dto in dtos) {
          if (dto.id == habitId && dto.deletedAt == null) {
            return [dto.toDomain()];
          }
        }
        return const <Habit>[];
      })
      .mapErrorsToFailures();

  @override
  FutureResult<Habit> getById(String habitId) => Result.guard(() async {
        final dto = _box.get(habitId);
        if (dto == null || dto.deletedAt != null) {
          throw StorageException('habit not found: $habitId');
        }
        return dto.toDomain();
      });

  @override
  FutureResult<Habit> upsert(Habit habit) => Result.guard(() async {
        final dto = HabitDto.fromDomain(habit);
        final previous = _box.get(habit.id)?.toJson();
        await _box.put(habit.id, dto);
        await _enqueue(previous: previous, next: dto.toJson(), id: habit.id);
        return habit;
      });

  @override
  FutureResult<void> softDelete(
    String habitId, {
    required DateTime deletedAt,
  }) =>
      Result.guard(() async {
        final existing = _box.get(habitId);
        if (existing == null || existing.deletedAt != null) {
          throw StorageException('habit not found: $habitId');
        }
        final entity = existing.toDomain();
        final dto = HabitDto.fromDomain(
          entity.copyWith(meta: entity.meta.tombstone(deletedAt)),
        );
        await _box.put(habitId, dto);
        await _enqueue(
          previous: existing.toJson(),
          next: dto.toJson(),
          id: habitId,
        );
      });

  Future<void> _enqueue({
    required Map<String, dynamic>? previous,
    required Map<String, dynamic> next,
    required String id,
  }) async {
    final op = buildSyncOperation(
      opId: _ids.newId(),
      entityType: SyncEntityType.habit,
      entityId: id,
      previous: previous,
      next: next,
    );
    if (op != null) {
      await _queue.enqueue(op);
    }
  }
}
