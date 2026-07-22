import 'package:hive_ce/hive.dart';

import 'package:himmah/core/error/error.dart';
import 'package:himmah/core/storage/box_streams.dart';
import 'package:himmah/core/sync/sync_delta.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/features/goals/data/models/goal_template_dto.dart';
import 'package:himmah/features/goals/domain/entities/goal_template.dart';
import 'package:himmah/features/goals/domain/repositories/goal_template_repository.dart';

/// Hive-backed, local-first [GoalTemplateRepository]. Conventions: see
/// `GoalRepository`.
class GoalTemplateRepositoryImpl implements GoalTemplateRepository {
  /// Creates the repository over the user's opened stores.
  GoalTemplateRepositoryImpl({
    required Box<GoalTemplateDto> box,
    required SyncQueue syncQueue,
    required IdGenerator idGenerator,
  })  : _box = box,
        _queue = syncQueue,
        _ids = idGenerator;

  final Box<GoalTemplateDto> _box;
  final SyncQueue _queue;
  final IdGenerator _ids;

  @override
  Stream<List<GoalTemplate>> watchTemplates() => watchBoxValues(_box)
      .map(
        (dtos) => dtos
            .where((d) => d.deletedAt == null)
            .map((d) => d.toDomain())
            .toList()
          ..sort((a, b) => b.meta.createdAt.compareTo(a.meta.createdAt)),
      )
      .mapErrorsToFailures();

  @override
  FutureResult<GoalTemplate> getById(String templateId) =>
      Result.guard(() async {
        final dto = _box.get(templateId);
        if (dto == null || dto.deletedAt != null) {
          throw StorageException('template not found: $templateId');
        }
        return dto.toDomain();
      });

  @override
  FutureResult<GoalTemplate> upsert(GoalTemplate template) =>
      Result.guard(() async {
        final dto = GoalTemplateDto.fromDomain(template);
        final previous = _box.get(template.id)?.toJson();
        await _box.put(template.id, dto);
        await _enqueue(
          previous: previous,
          next: dto.toJson(),
          id: template.id,
        );
        return template;
      });

  @override
  FutureResult<void> softDelete(
    String templateId, {
    required DateTime deletedAt,
  }) =>
      Result.guard(() async {
        final existing = _box.get(templateId);
        if (existing == null || existing.deletedAt != null) {
          throw StorageException('template not found: $templateId');
        }
        final entity = existing.toDomain();
        final dto = GoalTemplateDto.fromDomain(
          entity.copyWith(meta: entity.meta.tombstone(deletedAt)),
        );
        await _box.put(templateId, dto);
        await _enqueue(
          previous: existing.toJson(),
          next: dto.toJson(),
          id: templateId,
        );
      });

  Future<void> _enqueue({
    required Map<String, dynamic>? previous,
    required Map<String, dynamic> next,
    required String id,
  }) async {
    final op = buildSyncOperation(
      opId: _ids.newId(),
      entityType: SyncEntityType.goalTemplate,
      entityId: id,
      previous: previous,
      next: next,
    );
    if (op != null) {
      await _queue.enqueue(op);
    }
  }
}
