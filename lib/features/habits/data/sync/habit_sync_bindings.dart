/// The habits feature's sync registrations.
library;

import 'package:hive_ce/hive.dart';

import 'package:himmah/core/constants/firestore_paths.dart';
import 'package:himmah/core/sync/sync_entity_registry.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/features/habits/data/models/habit_dto.dart';
import 'package:himmah/features/habits/data/models/habit_log_dto.dart';


/// Builds the habits feature's [SyncEntityConfig]s over the opened boxes.
List<SyncEntityConfig> habitSyncConfigs({
  required String uid,
  required Box<HabitDto> habits,
  required LazyBox<HabitLogDto> habitLogs,
}) =>
    [
      SyncEntityConfig(
        entityType: SyncEntityType.habit,
        collectionPath: FirestorePaths.habits(uid),
        documentPath: (id, _) => '${FirestorePaths.habits(uid)}/$id',
        highStakesFields: const {'shareScope', 'sharedWith', 'deletedAt'},
        readLocalJson: (id) async => habits.get(id)?.toJson(),
        writeLocalJson: (id, json) =>
            habits.put(id, HabitDto.fromJson(json)),
      ),
      SyncEntityConfig(
        entityType: SyncEntityType.habitLog,
        collectionPath: FirestorePaths.habitLogs(uid),
        documentPath: (id, _) => '${FirestorePaths.habitLogs(uid)}/$id',
        readLocalJson: (id) async => (await habitLogs.get(id))?.toJson(),
        writeLocalJson: (id, json) =>
            habitLogs.put(id, HabitLogDto.fromJson(json)),
      ),
    ];
