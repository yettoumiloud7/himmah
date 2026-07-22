import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/data/models/goal_comment_dto.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/data/repositories/goal_comment_repository_impl.dart';
import 'package:himmah/features/goals/data/repositories/goal_log_repository_impl.dart';
import 'package:himmah/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:himmah/features/goals/domain/entities/goal_comment.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/core/domain/completion_status.dart';

import '../../../helpers/sequential_id_generator.dart';
import '../../../helpers/test_fixtures.dart';

void main() {
  var suffix = 0;
  late Box<GoalDto> goalsBox;
  late LazyBox<GoalLogDto> logsBox;
  late LazyBox<GoalCommentDto> commentsBox;
  late Box<SyncOperation> queueBox;
  late SyncQueue queue;
  late GoalRepositoryImpl goals;
  late GoalLogRepositoryImpl logs;
  late GoalCommentRepositoryImpl comments;

  setUpAll(() {
    Hive
      ..init(Directory.systemTemp.createTempSync('himmah_goal_repos').path)
      ..registerAdapter(GoalDtoAdapter())
      ..registerAdapter(GoalLogDtoAdapter())
      ..registerAdapter(GoalCommentDtoAdapter())
      ..registerAdapter(SyncOperationAdapter());
  });

  setUp(() async {
    final s = suffix++;
    goalsBox = await Hive.openBox<GoalDto>('r_goals_$s');
    logsBox = await Hive.openLazyBox<GoalLogDto>('r_logs_$s');
    commentsBox = await Hive.openLazyBox<GoalCommentDto>('r_comments_$s');
    queueBox = await Hive.openBox<SyncOperation>('r_queue_$s');
    queue = SyncQueue(queueBox);
    final ids = SequentialIdGenerator();
    goals = GoalRepositoryImpl(
      box: goalsBox,
      syncQueue: queue,
      idGenerator: ids,
    );
    logs = GoalLogRepositoryImpl(
      box: logsBox,
      syncQueue: queue,
      idGenerator: ids,
    );
    comments = GoalCommentRepositoryImpl(
      box: commentsBox,
      syncQueue: queue,
      idGenerator: ids,
    );
  });

  tearDownAll(() => Hive.close());

  group('GoalRepositoryImpl — reads', () {
    test('upsert then getById round-trips through storage', () async {
      final goal = goalFixture();

      await goals.upsert(goal);
      final result = await goals.getById(goal.id);

      expect(result, Success(goal));
    });

    test('getById on a missing goal fails with a StorageFailure', () async {
      final result = await goals.getById('nope');

      expect(result.failureOrNull, isA<StorageFailure>());
    });

    test('watchActiveGoals filters archived + tombstoned and sorts by '
        'priority', () async {
      final low = goalFixture(id: 'g-low').copyWith(
        priority: GoalPriority.low,
        title: 'Low priority',
      );
      final high = goalFixture(
        id: 'g-high',
        at: fixtureNow.add(const Duration(minutes: 1)),
      ).copyWith(priority: GoalPriority.high, title: 'High priority');
      final archived = goalFixture(id: 'g-arch')
          .copyWith(lifecycle: Lifecycle.archived, title: 'Archived');
      await goals.upsert(low);
      await goals.upsert(high);
      await goals.upsert(archived);
      await goals.softDelete('g-low', deletedAt: fixtureNow);

      final visible = await goals.watchActiveGoals().first;

      expect(visible.map((g) => g.id).toList(), ['g-high']);
    });

    test('watchGoalsDueOn applies the schedule', () async {
      await goals.upsert(goalFixture(id: 'g-daily'));
      await goals.upsert(
        goalFixture(id: 'g-once')
            .copyWith(recurrence: const Recurrence.oneTime()),
      );

      final due = await goals.watchGoalsDueOn(LocalDate(2026, 7, 6)).first;

      expect(due.map((g) => g.id).toList(), ['g-daily']);
    });
  });

  group('GoalRepositoryImpl — sync enqueueing (§2.9.1/§2.9.2)', () {
    test('a create enqueues the full document without the server key',
        () async {
      final goal = goalFixture();

      await goals.upsert(goal);

      final op = queue.operationFor(SyncEntityType.goal, goal.id)!;
      expect(op.opType, SyncOpType.create);
      expect(op.changedFields['id'], goal.id);
      expect(op.changedFields['title'], goal.title);
      expect(op.changedFields.containsKey('updatedAt'), isFalse);
      expect(op.enqueuedAt, GoalDto.fromDomain(goal).clientUpdatedAt);
    });

    test('a later edit enqueues only the changed fields', () async {
      final goal = goalFixture();
      await goals.upsert(goal);
      await queue.complete(queue.operationFor(SyncEntityType.goal, goal.id)!);

      final edited = goal.copyWith(
        title: 'Renamed',
        meta: goal.meta.touch(fixtureNow.add(const Duration(minutes: 2))),
      );
      await goals.upsert(edited);

      final op = queue.operationFor(SyncEntityType.goal, goal.id)!;
      expect(op.opType, SyncOpType.update);
      expect(
        op.changedFields.keys.toSet(),
        {'title', 'clientUpdatedAt'},
      );
    });

    test('re-upserting an identical goal enqueues nothing', () async {
      final goal = goalFixture();
      await goals.upsert(goal);
      await queue.complete(queue.operationFor(SyncEntityType.goal, goal.id)!);

      await goals.upsert(goal);

      expect(queue.length, 0);
    });

    test('softDelete enqueues a delete op carrying the tombstone',
        () async {
      final goal = goalFixture();
      await goals.upsert(goal);
      await queue.complete(queue.operationFor(SyncEntityType.goal, goal.id)!);

      final deletedAt = fixtureNow.add(const Duration(hours: 1));
      await goals.softDelete(goal.id, deletedAt: deletedAt);

      final op = queue.operationFor(SyncEntityType.goal, goal.id)!;
      expect(op.opType, SyncOpType.delete);
      expect(
        op.changedFields['deletedAt'],
        deletedAt.toIso8601String(),
      );
    });
  });

  group('GoalLogRepositoryImpl', () {
    GoalLog log(String id, LocalDate date, {DateTime? at}) => GoalLog(
          id: id,
          meta: SyncMeta.create(at ?? fixtureNow),
          goalId: 'g1',
          localDate: date,
          status: CompletionStatus.completed,
          loggedAt: at ?? fixtureNow,
        );

    test('watchLogsForGoal is newest-first and honors the limit',
        () async {
      await logs.upsert(log('l1', LocalDate(2026, 7, 1)));
      await logs.upsert(log('l2', LocalDate(2026, 7, 3)));
      await logs.upsert(log('l3', LocalDate(2026, 7, 2)));

      final latest = await logs.watchLogsForGoal('g1', limit: 2).first;

      expect(latest.map((l) => l.id).toList(), ['l2', 'l3']);
    });

    test('getLogsInRange is inclusive and chronological', () async {
      await logs.upsert(log('l1', LocalDate(2026, 7, 1)));
      await logs.upsert(log('l2', LocalDate(2026, 7, 3)));
      await logs.upsert(log('l3', LocalDate(2026, 7, 5)));

      final result = await logs.getLogsInRange(
        LocalDate(2026, 7, 1),
        LocalDate(2026, 7, 3),
      );

      expect(
        result.valueOrNull!.map((l) => l.id).toList(),
        ['l1', 'l2'],
      );
    });
  });

  group('GoalCommentRepositoryImpl', () {
    test('add enqueues with the goal as subcollection parent and the '
        'thread reads oldest-first', () async {
      final first = GoalComment(
        id: 'c1',
        meta: SyncMeta.create(fixtureNow),
        goalId: 'g1',
        authorUid: 'me',
        body: 'Started today',
      );
      final second = GoalComment(
        id: 'c2',
        meta: SyncMeta.create(fixtureNow.add(const Duration(minutes: 5))),
        goalId: 'g1',
        authorUid: 'partner',
        body: 'Ma sha Allah!',
      );

      await comments.add(second);
      await comments.add(first);

      final op = queue.operationFor(SyncEntityType.goalComment, 'c1')!;
      expect(op.parentId, 'g1');
      final thread = await comments.watchComments('g1').first;
      expect(thread.map((c) => c.id).toList(), ['c1', 'c2']);
    });
  });
}
