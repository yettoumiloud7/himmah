/// The goals feature's sync registrations — features construct configs;
/// core stays feature-free (registry docs).
library;

import 'package:hive_ce/hive.dart';

import 'package:himmah/core/constants/firestore_paths.dart';
import 'package:himmah/core/sync/sync_entity_registry.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/features/goals/data/models/goal_comment_dto.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/data/models/goal_template_dto.dart';


/// High-stakes fields for shareable aggregates (Database Architecture
/// §2.9.3).
const Set<String> _shareableHighStakes = {
  'shareScope',
  'sharedWith',
  'deletedAt',
};

/// Builds the goals feature's [SyncEntityConfig]s over the opened boxes.
List<SyncEntityConfig> goalSyncConfigs({
  required String uid,
  required Box<GoalDto> goals,
  required LazyBox<GoalLogDto> goalLogs,
  required LazyBox<GoalCommentDto> goalComments,
  required Box<GoalTemplateDto> goalTemplates,
}) =>
    [
      SyncEntityConfig(
        entityType: SyncEntityType.goal,
        collectionPath: FirestorePaths.goals(uid),
        documentPath: (id, _) => FirestorePaths.goalDoc(uid, id),
        highStakesFields: _shareableHighStakes,
        readLocalJson: (id) async => goals.get(id)?.toJson(),
        writeLocalJson: (id, json) =>
            goals.put(id, GoalDto.fromJson(json)),
      ),
      SyncEntityConfig(
        entityType: SyncEntityType.goalLog,
        collectionPath: FirestorePaths.goalLogs(uid),
        documentPath: (id, _) => '${FirestorePaths.goalLogs(uid)}/$id',
        readLocalJson: (id) async => (await goalLogs.get(id))?.toJson(),
        writeLocalJson: (id, json) =>
            goalLogs.put(id, GoalLogDto.fromJson(json)),
      ),
      SyncEntityConfig(
        entityType: SyncEntityType.goalTemplate,
        collectionPath: FirestorePaths.goalTemplates(uid),
        documentPath: (id, _) =>
            '${FirestorePaths.goalTemplates(uid)}/$id',
        readLocalJson: (id) async => goalTemplates.get(id)?.toJson(),
        writeLocalJson: (id, json) =>
            goalTemplates.put(id, GoalTemplateDto.fromJson(json)),
      ),
      // Comments: push-enabled via parentId; pull arrives with the M7
      // shared-goals listeners (collectionPath deliberately null).
      SyncEntityConfig(
        entityType: SyncEntityType.goalComment,
        documentPath: (id, parentId) {
          if (parentId == null) {
            throw StateError('goal_comment ops require parentId (goalId)');
          }
          return '${FirestorePaths.goalComments(uid, parentId)}/$id';
        },
        readLocalJson: (id) async => (await goalComments.get(id))?.toJson(),
        writeLocalJson: (id, json) =>
            goalComments.put(id, GoalCommentDto.fromJson(json)),
      ),
    ];
