import 'package:hive_ce/hive.dart';

import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/storage/box_streams.dart';
import 'package:himmah/core/sync/sync_delta.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';

/// Hive-backed, local-first [GoalRepository] (repository conventions:
/// see the interface). Every write lands in the box and enqueues its
/// field delta in the same call — Firestore never appears here
/// (Database Architecture §2.9.1 / §2.1.5).
class GoalRepositoryImpl implements GoalRepository {
  /// Creates the repository over the user's opened stores.
  GoalRepositoryImpl({
    required Box<GoalDto> box,
    required SyncQueue syncQueue,
    required IdGenerator idGenerator,
  })  : _box = box,
        _queue = syncQueue,
        _ids = idGenerator;

  final Box<GoalDto> _box;
  final SyncQueue _queue;
  final IdGenerator _ids;

  @override
  Stream<List<Goal>> watchActiveGoals() => watchBoxValues(_box)
      .map(
        (dtos) => dtos
            .where(
              (d) =>
                  d.deletedAt == null && d.lifecycle == Lifecycle.active.name,
            )
            .map((d) => d.toDomain())
            .toList()
          ..sort(_byPriorityThenCreation),
      )
      .mapErrorsToFailures();

  @override
  Stream<List<Goal>> watchGoalsDueOn(LocalDate date) => watchActiveGoals()
      .map(
        (goals) =>
            goals.where((g) => g.isDueOn(date)).toList(growable: false),
      )
      .mapErrorsToFailures();

  @override
  Stream<Goal> watchGoal(String goalId) => watchBoxValues(_box)
      .expand<Goal>((dtos) {
        for (final dto in dtos) {
          if (dto.id == goalId && dto.deletedAt == null) {
            return [dto.toDomain()];
          }
        }
        return const <Goal>[];
      })
      .mapErrorsToFailures();

  @override
  FutureResult<Goal> getById(String goalId) => Result.guard(() async {
        final dto = _box.get(goalId);
        if (dto == null || dto.deletedAt != null) {
          throw StorageException('goal not found: $goalId');
        }
        return dto.toDomain();
      });

  @override
  FutureResult<Goal> upsert(Goal goal) => Result.guard(() async {
        final dto = GoalDto.fromDomain(goal);
        final previous = _box.get(goal.id)?.toJson();
        await _box.put(goal.id, dto);
        await _enqueue(previous: previous, next: dto.toJson(), id: goal.id);
        return goal;
      });

  @override
  FutureResult<void> softDelete(
    String goalId, {
    required DateTime deletedAt,
  }) =>
      Result.guard(() async {
        final existing = _box.get(goalId);
        if (existing == null || existing.deletedAt != null) {
          throw StorageException('goal not found: $goalId');
        }
        final entity = existing.toDomain();
        final dto = GoalDto.fromDomain(
          entity.copyWith(meta: entity.meta.tombstone(deletedAt)),
        );
        await _box.put(goalId, dto);
        await _enqueue(
          previous: existing.toJson(),
          next: dto.toJson(),
          id: goalId,
        );
      });

  Future<void> _enqueue({
    required Map<String, dynamic>? previous,
    required Map<String, dynamic> next,
    required String id,
  }) async {
    final op = buildSyncOperation(
      opId: _ids.newId(),
      entityType: SyncEntityType.goal,
      entityId: id,
      previous: previous,
      next: next,
    );
    if (op != null) {
      await _queue.enqueue(op);
    }
  }

  static int _byPriorityThenCreation(Goal a, Goal b) {
    final priority = GoalPriority.values
        .indexOf(a.priority)
        .compareTo(GoalPriority.values.indexOf(b.priority));
    if (priority != 0) {
      return priority;
    }
    return a.meta.createdAt.compareTo(b.meta.createdAt);
  }
}
