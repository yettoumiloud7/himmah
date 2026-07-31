import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/usecases/log_goal_progress.dart';

import '../../../../helpers/fake_goal_log_repository.dart';
import '../../../../helpers/fixed_domain_clock.dart';
import '../../../../helpers/sequential_id_generator.dart';

void main() {
  final now = DateTime.utc(2026, 7, 20, 9, 30);
  final today = LocalDate.fromDateTime(now.toLocal());

  late FakeGoalLogRepository repository;
  late LogGoalProgress useCase;

  setUp(() {
    repository = FakeGoalLogRepository();
    useCase = LogGoalProgress(
      repository: repository,
      idGenerator: SequentialIdGenerator(),
      clock: FixedDomainClock(now),
    );
  });

  tearDown(() => repository.dispose());

  group('markTodayDone', () {
    test('creates a completed log for today with a stamped envelope',
        () async {
      final result = await useCase.markTodayDone('g1');

      final log = result.valueOrNull!;
      expect(log.goalId, 'g1');
      expect(log.localDate, today);
      expect(log.status, CompletionStatus.completed);
      expect(log.completionPct, 100);
      expect(log.loggedAt, now);
      expect(log.meta.createdAt, now);
      expect(repository.live, hasLength(1));
    });

    test('is idempotent for the same day — no duplicate facts', () async {
      final first = await useCase.markTodayDone('g1');
      final second = await useCase.markTodayDone('g1');

      expect(repository.live, hasLength(1));
      expect(second.valueOrNull!.id, first.valueOrNull!.id);
    });

    test('does not collide with another goal logged the same day',
        () async {
      await useCase.markTodayDone('g1');
      await useCase.markTodayDone('g2');

      expect(repository.live, hasLength(2));
    });

    test('revives a previously skipped entry for today in place', () async {
      repository.seed([
        GoalLog(
          id: 'existing',
          meta: SyncMeta.create(now.subtract(const Duration(hours: 2))),
          goalId: 'g1',
          localDate: today,
          status: CompletionStatus.skipped,
          completionPct: 0,
          skipReason: 'travel',
          loggedAt: now.subtract(const Duration(hours: 2)),
        ),
      ]);

      final result = await useCase.markTodayDone('g1');

      final log = result.valueOrNull!;
      expect(log.id, 'existing', reason: 'updated in place');
      expect(log.status, CompletionStatus.completed);
      expect(log.completionPct, 100);
      expect(log.skipReason, isNull);
      expect(repository.live, hasLength(1));
    });

    test('propagates a repository failure', () async {
      repository.failNextWith = const StorageFailure(message: 'disk');

      final result = await useCase.markTodayDone('g1');

      expect(result.failureOrNull, isA<StorageFailure>());
      expect(repository.live, isEmpty);
    });
  });

  group('undoToday', () {
    test('tombstones today\'s entry', () async {
      await useCase.markTodayDone('g1');

      final result = await useCase.undoToday('g1');

      expect(result.isSuccess, isTrue);
      expect(repository.live, isEmpty);
    });

    test('succeeds silently when nothing is logged', () async {
      final result = await useCase.undoToday('g1');

      expect(result.isSuccess, isTrue);
    });

    test('leaves other days untouched', () async {
      repository.seed([
        GoalLog(
          id: 'yesterday',
          meta: SyncMeta.create(now),
          goalId: 'g1',
          localDate: today.addDays(-1),
          status: CompletionStatus.completed,
          loggedAt: now,
        ),
      ]);
      await useCase.markTodayDone('g1');

      await useCase.undoToday('g1');

      expect(repository.live, hasLength(1));
      expect(repository.live.single.id, 'yesterday');
    });
  });

  group('todayLog', () {
    test('reports null when unlogged and the entry once logged', () async {
      expect((await useCase.todayLog('g1')).valueOrNull, isNull);

      await useCase.markTodayDone('g1');

      expect((await useCase.todayLog('g1')).valueOrNull, isNotNull);
    });
  });
}
