import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/constants/firestore_paths.dart';
import 'package:himmah/core/constants/hive_box_names.dart';
import 'package:himmah/core/constants/hive_type_ids.dart';

void main() {
  group('HiveTypeIds registry law', () {
    test('every allocated id is unique', () {
      final ids = HiveTypeIds.all;

      expect(
        ids.toSet().length,
        ids.length,
        reason: 'duplicate Hive typeIds corrupt installed bases — '
            'Database Architecture §2.7',
      );
    });

    test('every allocated id is within the Hive-usable range (0–223)', () {
      for (final id in HiveTypeIds.all) {
        expect(id, inInclusiveRange(0, 223));
      }
    });

    test('ids sit inside their owning feature ranges', () {
      expect(HiveTypeIds.syncOperation, inInclusiveRange(0, 9));
      expect(HiveTypeIds.userProfile, inInclusiveRange(10, 19));
      expect(HiveTypeIds.goal, inInclusiveRange(20, 34));
      expect(HiveTypeIds.habit, inInclusiveRange(35, 44));
      expect(HiveTypeIds.worshipLog, inInclusiveRange(45, 59));
      expect(HiveTypeIds.studySession, inInclusiveRange(60, 69));
      expect(HiveTypeIds.healthLog, inInclusiveRange(70, 79));
      expect(HiveTypeIds.journalEntry, inInclusiveRange(80, 89));
      expect(HiveTypeIds.kpiDaily, inInclusiveRange(90, 99));
      expect(HiveTypeIds.achievement, inInclusiveRange(100, 109));
      expect(HiveTypeIds.reminder, inInclusiveRange(110, 119));
      expect(HiveTypeIds.partnership, inInclusiveRange(120, 129));
    });
  });

  group('HiveBoxNames per-user isolation', () {
    test('per-user boxes embed the uid (Design Decision 5)', () {
      const uid = 'abc123';

      expect(HiveBoxNames.goals(uid), 'u_abc123_goals');
      expect(HiveBoxNames.syncQueue(uid), 'u_abc123_sync_queue');
      expect(HiveBoxNames.journal(uid), 'u_abc123_journal');
    });

    test('two users never share a box name', () {
      expect(
        HiveBoxNames.goals('userA'),
        isNot(equals(HiveBoxNames.goals('userB'))),
      );
    });

    test('the global settings box is not user-namespaced', () {
      expect(HiveBoxNames.settings, 'settings');
      expect(HiveBoxNames.settings.startsWith('u_'), isFalse);
    });
  });

  group('FirestorePaths builders', () {
    const uid = 'user1';

    test('per-user subtree paths match Database Architecture §2.4', () {
      expect(FirestorePaths.userDoc(uid), 'users/user1');
      expect(FirestorePaths.goals(uid), 'users/user1/goals');
      expect(FirestorePaths.goalDoc(uid, 'g1'), 'users/user1/goals/g1');
      expect(
        FirestorePaths.goalComments(uid, 'g1'),
        'users/user1/goals/g1/comments',
      );
      expect(FirestorePaths.goalLogs(uid), 'users/user1/goal_logs');
      expect(FirestorePaths.worshipLogs(uid), 'users/user1/worship_logs');
      expect(FirestorePaths.kpiDaily(uid), 'users/user1/kpi_daily');
      expect(FirestorePaths.quranState(uid), 'users/user1/state/quran');
      expect(
        FirestorePaths.gamificationState(uid),
        'users/user1/state/gamification',
      );
    });

    test('paths contain no accidental double slashes or blanks', () {
      final paths = <String>[
        FirestorePaths.userDoc(uid),
        FirestorePaths.goalDoc(uid, 'g1'),
        FirestorePaths.goalComments(uid, 'g1'),
        FirestorePaths.healthLogs(uid),
        FirestorePaths.journalEntries(uid),
        FirestorePaths.devices(uid),
      ];

      for (final path in paths) {
        expect(path, isNot(contains('//')));
        expect(path.split('/'), everyElement(isNotEmpty));
      }
    });
  });

  group('FirestorePaths.partnershipId', () {
    test('is deterministic regardless of argument order', () {
      expect(
        FirestorePaths.partnershipId('zaid', 'amina'),
        FirestorePaths.partnershipId('amina', 'zaid'),
      );
      expect(FirestorePaths.partnershipId('zaid', 'amina'), 'amina_zaid');
    });

    test('rejects a self-partnership', () {
      expect(
        () => FirestorePaths.partnershipId('same', 'same'),
        throwsArgumentError,
      );
    });

    test('partnership document path composes from the deterministic id', () {
      final pairId = FirestorePaths.partnershipId('b_user', 'a_user');

      expect(
        FirestorePaths.partnershipDoc(pairId),
        'partnerships/a_user_b_user',
      );
    });
  });
}
