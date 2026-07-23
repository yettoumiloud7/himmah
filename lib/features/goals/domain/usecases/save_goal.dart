import 'package:himmah/core/domain/domain_clock.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';

/// Creates and updates goals — the write path behind the goal form.
///
/// Identity and time are owned here, never by entities or repositories
/// (DDD purity; `DomainClock` rule): [create] mints the UUIDv7 and stamps
/// a fresh envelope, [update] advances `updatedAt` on an existing one.
///
/// **Callers must validate input first.** Domain invariants are asserts,
/// so constructing a `Goal` with a blank title throws rather than
/// returning a failure — the form validates before reaching this point
/// (see `GoalFormScreen`). This use case is the last line of defence,
/// not the first.
class SaveGoal {
  /// Creates the use case over its collaborators.
  const SaveGoal({
    required GoalRepository repository,
    required IdGenerator idGenerator,
    required DomainClock clock,
  })  : _repository = repository,
        _ids = idGenerator,
        _clock = clock;

  final GoalRepository _repository;
  final IdGenerator _ids;
  final DomainClock _clock;

  /// Persists a brand-new goal built from validated form input.
  FutureResult<Goal> create({
    required String title,
    required GoalCategory category,
    required GoalPriority priority,
    required Recurrence recurrence,
    required LocalDate startDate,
    String description = '',
  }) {
    final goal = Goal(
      id: _ids.newId(),
      meta: SyncMeta.create(_clock.nowUtc()),
      title: title.trim(),
      description: description.trim(),
      category: category,
      priority: priority,
      recurrence: recurrence,
      startDate: startDate,
    );
    return _repository.upsert(goal);
  }

  /// Persists edits to [goal], advancing its `updatedAt` stamp so the
  /// sync delta and the LWW ordering are correct.
  FutureResult<Goal> update(Goal goal) => _repository.upsert(
        goal.copyWith(meta: goal.meta.touch(_clock.nowUtc())),
      );
}
