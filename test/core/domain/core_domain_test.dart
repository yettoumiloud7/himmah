import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/ai_insight.dart';
import 'package:himmah/core/domain/attachment.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/domain/tag.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 10, 30);

  group('SyncMeta', () {
    test('create stamps identical UTC created/updated instants', () {
      final localNow = DateTime(2026, 7, 3, 11, 30);

      final meta = SyncMeta.create(localNow);

      expect(meta.createdAt.isUtc, isTrue);
      expect(meta.updatedAt, meta.createdAt);
      expect(meta.version, 1);
      expect(meta.isDeleted, isFalse);
      expect(meta.deletedAt, isNull);
      expect(meta.serverUpdatedAt, isNull);
    });

    test('touch advances only updatedAt', () {
      final meta = SyncMeta.create(now);
      final later = now.add(const Duration(minutes: 5));

      final touched = meta.touch(later);

      expect(touched.updatedAt, later);
      expect(touched.createdAt, meta.createdAt);
    });

    test('tombstone records the deletion instant (deletedAt, not a flag)',
        () {
      final meta = SyncMeta.create(now);
      final deleteTime = now.add(const Duration(days: 1));

      final dead = meta.tombstone(deleteTime);

      expect(dead.isDeleted, isTrue);
      expect(dead.deletedAt, deleteTime);
      expect(dead.updatedAt, deleteTime);
    });

    test('isSynced reflects whether the server has the latest edit', () {
      final meta = SyncMeta.create(now);

      expect(meta.isSynced, isFalse); // never pushed
      final acked = meta.copyWith(serverUpdatedAt: meta.updatedAt);
      expect(acked.isSynced, isTrue);
      final editedAfterAck =
          acked.touch(now.add(const Duration(minutes: 1)));
      expect(editedAfterAck.isSynced, isFalse);
    });
  });

  group('Reserved shared entities — invariants', () {
    test('Tag requires a name', () {
      expect(
        () => Tag(id: 't1', meta: SyncMeta.create(now), name: '   '),
        throwsA(isA<AssertionError>()),
      );
    });

    test('Attachment rejects a negative size and defaults to pendingUpload',
        () {
      final attachment = Attachment(
        id: 'a1',
        meta: SyncMeta.create(now),
        ownerType: AttachmentOwnerType.journalEntry,
        ownerId: '2026-07-03',
        fileName: 'photo.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: 1024,
      );

      expect(attachment.status, AttachmentStatus.pendingUpload);
      expect(
        () => attachment.copyWith(sizeBytes: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('AiInsight is fresh until acknowledged', () {
      final insight = AiInsight(
        id: 'i1',
        meta: SyncMeta.create(now),
        kind: 'weekly_pattern',
        title: 'Fajr consistency is rising',
        body: 'You completed Fajr 6 of the last 7 days.',
        generatedAt: now,
      );

      expect(insight.isFresh, isTrue);
      expect(
        insight.copyWith(acknowledgedAt: now).isFresh,
        isFalse,
      );
    });
  });
}
