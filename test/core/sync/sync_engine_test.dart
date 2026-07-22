import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:himmah/core/constants/firestore_paths.dart';
import 'package:himmah/core/error/exceptions.dart';
import 'package:himmah/core/error/result.dart';
import 'package:himmah/core/sync/sync_engine.dart';
import 'package:himmah/core/sync/sync_entity_registry.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/features/goals/data/models/goal_comment_dto.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/data/models/goal_template_dto.dart';
import 'package:himmah/features/goals/data/sync/goal_sync_bindings.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';

import '../../helpers/fake_remote_gateway.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  const uid = 'user1';
  const myDevice = 'device-A';
  var suffix = 0;

  late Box<GoalDto> goals;
  late LazyBox<GoalLogDto> goalLogs;
  late LazyBox<GoalCommentDto> goalComments;
  late Box<GoalTemplateDto> goalTemplates;
  late Box<SyncOperation> queueBox;
  late Box<String> stateBox;
  late SyncQueue queue;
  late FakeRemoteSyncGateway gateway;
  late SyncEngine engine;

  String goalPath(String id) => FirestorePaths.goalDoc(uid, id);

  setUpAll(() {
    Hive
      ..init(Directory.systemTemp.createTempSync('himmah_engine').path)
      ..registerAdapter(SyncOperationAdapter())
      ..registerAdapter(GoalDtoAdapter())
      ..registerAdapter(GoalLogDtoAdapter())
      ..registerAdapter(GoalCommentDtoAdapter())
      ..registerAdapter(GoalTemplateDtoAdapter());
  });

  setUp(() async {
    final s = suffix++;
    goals = await Hive.openBox<GoalDto>('e_goals_$s');
    goalLogs = await Hive.openLazyBox<GoalLogDto>('e_glogs_$s');
    goalComments = await Hive.openLazyBox<GoalCommentDto>('e_gcom_$s');
    goalTemplates = await Hive.openBox<GoalTemplateDto>('e_gtpl_$s');
    queueBox = await Hive.openBox<SyncOperation>('e_queue_$s');
    stateBox = await Hive.openBox<String>('e_state_$s');
    queue = SyncQueue(queueBox);
    gateway = FakeRemoteSyncGateway();
    engine = SyncEngine(
      queue: queue,
      gateway: gateway,
      registry: SyncEntityRegistry(
        goalSyncConfigs(
          uid: uid,
          goals: goals,
          goalLogs: goalLogs,
          goalComments: goalComments,
          goalTemplates: goalTemplates,
        ),
      ),
      syncStateBox: stateBox,
      deviceId: myDevice,
    );
  });

  tearDownAll(() => Hive.close());

  /// Seeds a local goal + its create op, as a repository would.
  Future<Goal> seedLocalCreate(String id) async {
    final goal = goalFixture(id: id);
    final dto = GoalDto.fromDomain(goal);
    await goals.put(id, dto);
    await queue.enqueue(
      SyncOperation(
        opId: 'op-$id',
        entityType: SyncEntityType.goal,
        entityId: id,
        opType: SyncOpType.create,
        changedFields: Map<String, dynamic>.from(dto.toJson())
          ..remove('updatedAt'),
        enqueuedAt: dto.clientUpdatedAt,
      ),
    );
    return goal;
  }

  group('Push (§2.9.3)', () {
    test('drains a create: merge write lands with device stamp and no '
        'client-sent updatedAt; op removed; local sync indicator set',
        () async {
      await seedLocalCreate('g1');

      final result = await engine.pushPending();

      expect(result, const Success<int>(1));
      expect(gateway.mergedPaths, [goalPath('g1')]);
      final remote = gateway.documents[goalPath('g1')]!;
      expect(remote['by'], myDevice);
      expect(remote['title'], 'Read Quran daily');
      expect(queue.length, 0);
      // Advisory approximation: serverUpdatedAt := clientUpdatedAt.
      final local = goals.get('g1')!;
      expect(local.serverUpdatedAt, local.clientUpdatedAt);
    });

    test('a network failure records the attempt and stops the drain',
        () async {
      await seedLocalCreate('g1');
      await seedLocalCreate('g2');
      gateway.failNextWith = const NetworkException('offline');

      final result = await engine.pushPending();

      expect(result, const Success<int>(0));
      final first = queue.snapshotOrdered().first;
      expect(first.attempts, 1);
      expect(first.status, SyncOpStatus.error);
      // Drain stopped: the second op was never attempted.
      expect(queue.snapshotOrdered()[1].attempts, 0);
      expect(gateway.mergedPaths, isEmpty);
    });

    test('a diverged high-stakes base marks the op as conflict and does '
        'not write', () async {
      final goal = await seedLocalCreate('g1');
      // Simulate: entity previously synced at S0, another device moved
      // the server on, and our pending op touches sharedWith.
      gateway.seed(goalPath('g1'), {'title': goal.title});
      await queue.complete(queue.snapshotOrdered().first);
      await queue.enqueue(
        SyncOperation(
          opId: 'op-hs',
          entityType: SyncEntityType.goal,
          entityId: 'g1',
          opType: SyncOpType.update,
          changedFields: const {
            'sharedWith': ['partner-uid'],
            'clientUpdatedAt': '2026-07-06T10:00:00.000Z',
          },
          baseServerUpdatedAt: '2020-01-01T00:00:00.000Z',
          enqueuedAt: '2026-07-06T10:00:00.000Z',
        ),
      );

      final result = await engine.pushPending();

      expect(result, const Success<int>(0));
      final held = queue.operationFor(SyncEntityType.goal, 'g1')!;
      expect(held.status, SyncOpStatus.conflict);
      expect(gateway.mergedPaths, isEmpty);
    });
  });

  group('Pull (§2.9.4)', () {
    test('applies remote docs, suppresses own echoes, advances the '
        'checkpoint, and is idempotent', () async {
      gateway.seed(goalPath('g-mine'), {
        ...GoalDto.fromDomain(goalFixture(id: 'g-mine')).toJson(),
        'by': myDevice,
      });
      gateway.seed(goalPath('g-other'), {
        ...GoalDto.fromDomain(goalFixture(id: 'g-other')).toJson(),
        'by': 'device-B',
      });

      final first = await engine.pullAll();
      expect(first, const Success<int>(1));
      expect(goals.get('g-other'), isNotNull);
      expect(goals.get('g-mine'), isNull, reason: 'own echo skipped');
      final other = goals.get('g-other')!;
      expect(other.serverUpdatedAt, isNotNull);

      final second = await engine.pullAll();
      expect(
        second,
        const Success<int>(0),
        reason: 'checkpoint advanced past both docs',
      );
    });

    test('pending local edits win per-field over incoming remote state',
        () async {
      // Local pending rename…
      final goal = goalFixture(id: 'g1');
      await goals.put('g1', GoalDto.fromDomain(goal));
      await queue.enqueue(
        SyncOperation(
          opId: 'op-title',
          entityType: SyncEntityType.goal,
          entityId: 'g1',
          opType: SyncOpType.update,
          changedFields: const {
            'title': 'Local new title',
            'clientUpdatedAt': '2026-07-06T11:00:00.000Z',
          },
          enqueuedAt: '2026-07-06T11:00:00.000Z',
        ),
      );
      // …while another device changed title AND description remotely.
      gateway.seed(goalPath('g1'), {
        ...GoalDto.fromDomain(goal).toJson(),
        'title': 'Remote title',
        'description': 'Remote description',
        'by': 'device-B',
      });

      await engine.pullAll();

      final local = goals.get('g1')!;
      expect(local.title, goal.title, reason: 'protected: pending locally');
      expect(local.description, 'Remote description');
    });
  });
}
