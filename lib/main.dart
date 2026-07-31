import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'package:himmah/app.dart';
import 'package:himmah/core/constants/hive_box_names.dart';
import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/di/providers.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/features/goals/data/models/goal_comment_dto.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/data/models/goal_template_dto.dart';
import 'package:himmah/features/habits/data/models/habit_dto.dart';
import 'package:himmah/features/habits/data/models/habit_log_dto.dart';

/// Milestone 1 runs fully offline under this fixed local identity;
/// Milestone 4 (Auth) replaces it with the Firebase uid and migrates the
/// per-user boxes (Database Architecture D5).
const String _localUid = 'local';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  _registerAdapters();

  // Open the stores this milestone reads/writes. Later slices open their
  // own boxes as they ship; the sync engine (Milestone 4) opens the rest.
  final goalsBox =
      await Hive.openBox<GoalDto>(HiveBoxNames.goals(_localUid));
  final goalLogsBox =
      await Hive.openLazyBox<GoalLogDto>(HiveBoxNames.goalLogs(_localUid));
  final syncQueueBox =
      await Hive.openBox<SyncOperation>(HiveBoxNames.syncQueue(_localUid));

  runApp(
    ProviderScope(
      overrides: [
        currentUidProvider.overrideWithValue(_localUid),
        goalBoxProvider.overrideWithValue(goalsBox),
        goalLogBoxProvider.overrideWithValue(goalLogsBox),
        syncQueueBoxProvider.overrideWithValue(syncQueueBox),
      ],
      child: const HimmahApp(),
    ),
  );
}

/// Registers all seven hand-written adapters, idempotently. Every adapter
/// registers at startup — even those whose boxes open in later slices —
/// so a future box-open can never hit an unregistered typeId.
void _registerAdapters() {
  if (!Hive.isAdapterRegistered(HiveTypeIds.syncOperation)) {
    Hive.registerAdapter(SyncOperationAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
    Hive.registerAdapter(GoalDtoAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.goalLog)) {
    Hive.registerAdapter(GoalLogDtoAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.goalComment)) {
    Hive.registerAdapter(GoalCommentDtoAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.goalTemplate)) {
    Hive.registerAdapter(GoalTemplateDtoAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.habit)) {
    Hive.registerAdapter(HabitDtoAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.habitLog)) {
    Hive.registerAdapter(HabitLogDtoAdapter());
  }
}
