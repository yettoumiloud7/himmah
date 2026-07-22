import 'package:himmah/core/error/result.dart';
import 'package:himmah/features/goals/domain/entities/goal_template.dart';

/// Repository contract for [GoalTemplate] blueprints (Database
/// Architecture rev 1.2). Conventions: see `GoalRepository`. Built-in
/// suggested templates are content, not user data — they never pass
/// through this contract.
abstract interface class GoalTemplateRepository {
  /// Live view of the user's saved templates, newest first.
  Stream<List<GoalTemplate>> watchTemplates();

  /// Fetches one template; fails with a `StorageFailure` when absent.
  FutureResult<GoalTemplate> getById(String templateId);

  /// Creates or updates a template; echoes the persisted entity.
  FutureResult<GoalTemplate> upsert(GoalTemplate template);

  /// Soft-deletes a template (tombstone at [deletedAt]).
  FutureResult<void> softDelete(
    String templateId, {
    required DateTime deletedAt,
  });
}
