import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';

void main() {
  late Box<SyncOperation> box;
  late SyncQueue queue;
  var boxCounter = 0;

  SyncOperation op({
    required String entityId,
    SyncOpType type = SyncOpType.update,
    Map<String, dynamic> fields = const {'title': 'x'},
    String enqueuedAt = '2026-07-06T09:00:00.000Z',
    String? base,
  }) =>
      SyncOperation(
        opId: 'op-$entityId-${type.name}-$enqueuedAt',
        entityType: SyncEntityType.goal,
        entityId: entityId,
        opType: type,
        changedFields: fields,
        baseServerUpdatedAt: base,
        enqueuedAt: enqueuedAt,
      );

  setUpAll(() {
    Hive
      ..init(Directory.systemTemp.createTempSync('himmah_queue').path)
      ..registerAdapter(SyncOperationAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<SyncOperation>('queue_${boxCounter++}');
    queue = SyncQueue(box);
  });

  tearDownAll(() => Hive.close());

  group('Enqueue & coalescing (Database Architecture §2.9.2)', () {
    test('one operation per entity: update+update merges fields, keeps '
        'the original opId, FIFO slot, and base', () async {
      await queue.enqueue(
        op(entityId: 'g1', fields: const {'title': 'a'}, base: 'S1'),
      );
      await queue.enqueue(
        op(
          entityId: 'g1',
          fields: const {'description': 'b'},
          enqueuedAt: '2026-07-06T09:05:00.000Z',
        ),
      );

      expect(queue.length, 1);
      final merged = queue.operationFor(SyncEntityType.goal, 'g1')!;
      expect(merged.changedFields, {'title': 'a', 'description': 'b'});
      expect(merged.enqueuedAt, '2026-07-06T09:00:00.000Z');
      expect(merged.baseServerUpdatedAt, 'S1');
    });

    test('newer values win per field', () async {
      await queue.enqueue(op(entityId: 'g1', fields: const {'title': 'a'}));
      await queue.enqueue(op(entityId: 'g1', fields: const {'title': 'b'}));

      expect(
        queue.operationFor(SyncEntityType.goal, 'g1')!.changedFields,
        {'title': 'b'},
      );
    });

    test('create + update stays a create (full first push)', () async {
      await queue.enqueue(
        op(
          entityId: 'g1',
          type: SyncOpType.create,
          fields: const {'id': 'g1', 'title': 'a'},
        ),
      );
      await queue.enqueue(op(entityId: 'g1', fields: const {'title': 'b'}));

      final merged = queue.operationFor(SyncEntityType.goal, 'g1')!;
      expect(merged.opType, SyncOpType.create);
      expect(merged.changedFields['title'], 'b');
    });

    test('update + delete becomes a delete', () async {
      await queue.enqueue(op(entityId: 'g1'));
      await queue.enqueue(
        op(
          entityId: 'g1',
          type: SyncOpType.delete,
          fields: const {'deletedAt': '2026-07-06T10:00:00.000Z'},
        ),
      );

      final merged = queue.operationFor(SyncEntityType.goal, 'g1')!;
      expect(merged.opType, SyncOpType.delete);
      expect(merged.changedFields.containsKey('deletedAt'), isTrue);
    });

    test('create + delete annihilates — the entity never existed '
        'remotely', () async {
      await queue.enqueue(op(entityId: 'g1', type: SyncOpType.create));
      await queue.enqueue(op(entityId: 'g1', type: SyncOpType.delete));

      expect(queue.length, 0);
    });

    test('coalescing resets attempts and error state', () async {
      await queue.enqueue(op(entityId: 'g1'));
      await queue.fail(
        queue.operationFor(SyncEntityType.goal, 'g1')!,
        'offline',
      );
      await queue.enqueue(op(entityId: 'g1', fields: const {'title': 'b'}));

      final merged = queue.operationFor(SyncEntityType.goal, 'g1')!;
      expect(merged.attempts, 0);
      expect(merged.status, SyncOpStatus.pending);
      expect(merged.lastError, isNull);
    });
  });

  group('Ordering & lifecycle', () {
    test('snapshotOrdered is FIFO by enqueuedAt', () async {
      await queue.enqueue(
        op(entityId: 'g2', enqueuedAt: '2026-07-06T09:30:00.000Z'),
      );
      await queue.enqueue(
        op(entityId: 'g1', enqueuedAt: '2026-07-06T09:00:00.000Z'),
      );

      expect(
        queue.snapshotOrdered().map((o) => o.entityId).toList(),
        ['g1', 'g2'],
      );
    });

    test('fail increments attempts; conflict holds the op; complete '
        'removes it', () async {
      await queue.enqueue(op(entityId: 'g1'));
      final queued = queue.operationFor(SyncEntityType.goal, 'g1')!;

      await queue.fail(queued, 'boom');
      expect(
        queue.operationFor(SyncEntityType.goal, 'g1')!.attempts,
        1,
      );

      await queue.fail(
        queue.operationFor(SyncEntityType.goal, 'g1')!,
        'diverged',
        conflict: true,
      );
      expect(
        queue.operationFor(SyncEntityType.goal, 'g1')!.status,
        SyncOpStatus.conflict,
      );

      await queue.complete(queue.operationFor(SyncEntityType.goal, 'g1')!);
      expect(queue.length, 0);
    });
  });
}
