import 'package:hive_ce/hive.dart';

import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/storage/box_streams.dart';
import 'package:himmah/core/sync/sync_delta.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/features/goals/data/models/goal_comment_dto.dart';
import 'package:himmah/features/goals/domain/entities/goal_comment.dart';
import 'package:himmah/features/goals/domain/repositories/goal_comment_repository.dart';

/// Hive-backed, local-first [GoalCommentRepository]. Remote comments live
/// in the goal's subcollection, so ops carry `parentId = goalId`.
/// Conventions: see `GoalRepository`.
class GoalCommentRepositoryImpl implements GoalCommentRepository {
  /// Creates the repository over the user's opened stores.
  GoalCommentRepositoryImpl({
    required LazyBox<GoalCommentDto> box,
    required SyncQueue syncQueue,
    required IdGenerator idGenerator,
  })  : _box = box,
        _queue = syncQueue,
        _ids = idGenerator;

  final LazyBox<GoalCommentDto> _box;
  final SyncQueue _queue;
  final IdGenerator _ids;

  @override
  Stream<List<GoalComment>> watchComments(String goalId) =>
      watchLazyBoxValues(_box)
          .map(
            (dtos) => dtos
                .where((d) => d.goalId == goalId && d.deletedAt == null)
                .map((d) => d.toDomain())
                .toList()
              ..sort((a, b) => a.meta.createdAt.compareTo(b.meta.createdAt)),
          )
          .mapErrorsToFailures();

  @override
  FutureResult<GoalComment> add(GoalComment comment) => _persist(comment);

  @override
  FutureResult<GoalComment> update(GoalComment comment) => _persist(comment);

  @override
  FutureResult<void> softDelete(
    String commentId, {
    required DateTime deletedAt,
  }) =>
      Result.guard(() async {
        final existing = await _box.get(commentId);
        if (existing == null || existing.deletedAt != null) {
          throw StorageException('comment not found: $commentId');
        }
        final entity = existing.toDomain();
        final dto = GoalCommentDto.fromDomain(
          entity.copyWith(meta: entity.meta.tombstone(deletedAt)),
        );
        await _box.put(commentId, dto);
        await _enqueue(
          previous: existing.toJson(),
          next: dto.toJson(),
          comment: entity,
        );
      });

  FutureResult<GoalComment> _persist(GoalComment comment) =>
      Result.guard(() async {
        final dto = GoalCommentDto.fromDomain(comment);
        final previous = (await _box.get(comment.id))?.toJson();
        await _box.put(comment.id, dto);
        await _enqueue(
          previous: previous,
          next: dto.toJson(),
          comment: comment,
        );
        return comment;
      });

  Future<void> _enqueue({
    required Map<String, dynamic>? previous,
    required Map<String, dynamic> next,
    required GoalComment comment,
  }) async {
    final op = buildSyncOperation(
      opId: _ids.newId(),
      entityType: SyncEntityType.goalComment,
      entityId: comment.id,
      parentId: comment.goalId,
      previous: previous,
      next: next,
    );
    if (op != null) {
      await _queue.enqueue(op);
    }
  }
}
