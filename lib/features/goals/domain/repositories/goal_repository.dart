import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';

/// Repository contract for the [Goal] aggregate (ADR-008; implemented by
/// the data layer in Task 7 against Database Architecture §2.4/§2.9).
///
/// ## Contract conventions (authoritative for every Himmah repository)
///
/// 1. **User scope is bound at construction** (DI, ADR-009): interfaces
///    never take a `uid` — an implementation serves exactly the signed-in
///    user's per-user stores (Database Architecture D5).
/// 2. **Commands return [FutureResult]** — never throw across the domain
///    boundary; implementations funnel data-source errors through
///    `Result.guard` (System Architecture §2.11).
/// 3. **Watches return `Stream`s of domain entities**, served from Hive
///    (the source of truth, ADR-010) and therefore emitting instantly and
///    offline. Failures surface as stream errors carrying a `Failure`
///    (mapped via `mapExceptionToFailure`); Riverpod's `AsyncValue`
///    consumes both channels naturally.
/// 4. **Tombstones are filtered by default** (`SyncMeta.deletedAt`):
///    reads never surface soft-deleted entities. The sync engine reads
///    raw stores directly — no `includeDeleted` flags leak into domain
///    contracts.
/// 5. **Writes are local-first**: an [upsert] resolves as soon as Hive
///    accepts it, with the sync push queued behind it (Database
///    Architecture §2.9.1) — success means "durably recorded on device",
///    never "reached the server".
///
/// Sibling repositories reference these conventions instead of restating
/// them.
abstract interface class GoalRepository {
  /// Live view of all active (non-archived, non-deleted) goals, ordered
  /// by priority then creation.
  Stream<List<Goal>> watchActiveGoals();

  /// Live view of the goals whose schedule places them on [date]
  /// (delegates to `Goal.isDueOn`) — the dashboard's "today" feed.
  Stream<List<Goal>> watchGoalsDueOn(LocalDate date);

  /// Live view of one goal; emits nothing further after deletion.
  Stream<Goal> watchGoal(String goalId);

  /// Fetches one goal by id; fails with a `StorageFailure` when absent.
  FutureResult<Goal> getById(String goalId);

  /// Creates or updates [goal]; echoes the persisted entity.
  FutureResult<Goal> upsert(Goal goal);

  /// Soft-deletes the goal (tombstone at [deletedAt], supplied by the
  /// calling use case's `DomainClock` — repositories never read clocks).
  FutureResult<void> softDelete(String goalId, {required DateTime deletedAt});
}
