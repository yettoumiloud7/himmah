import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/habits/data/models/habit_dto.dart';
import 'package:himmah/features/habits/data/models/habit_log_dto.dart';
import 'package:himmah/features/habits/data/repositories/habit_log_repository_impl.dart';
import 'package:himmah/features/habits/data/repositories/habit_repository_impl.dart';
import 'package:himmah/features/habits/domain/entities/habit_log.dart';

import '../../../helpers/sequential_id_generator.dart';
import '../../../helpers/test_fixtures.dart';

void main() {
  var suffix = 0;
  late Box<HabitDto> habitsBox;
  late LazyBox<HabitLogDto> logsBox;
  late SyncQueue queue;
  late HabitRepositoryImpl habits;
  late HabitLogRepositoryImpl logs;

  setUpAll(() {
    Hive
      ..init(Directory.systemTemp.createTempSync('himmah_habit_repos').path)
      ..registerAdapter(HabitDtoAdapter())
      ..registerAdapter(HabitLogDtoAdapter())
      ..registerAdapter(SyncOperationAdapter());
  });

  setUp(() async {
    final s = suffix++;
    habitsBox = await Hive.openBox<HabitDto>('rh_habits_$s');
    logsBox = await Hive.openLazyBox<HabitLogDto>('rh_logs_$s');
    queue = SyncQueue(await Hive.openBox<SyncOperation>('rh_queue_$s'));
    final ids = SequentialIdGenerator();
    habits = HabitRepositoryImpl(
      box: habitsBox,
      syncQueue: queue,
      idGenerator: ids,
    );
    logs = HabitLogRepositoryImpl(
      box: logsBox,
      syncQueue: queue,
      idGenerator: ids,
    );
  });

  tearDownAll(() => Hive.close());

  test('upsert + watchActiveHabits + tombstone filtering', () async {
    final habit = habitFixture();
    await habits.upsert(habit);

    expect(await habits.watchActiveHabits().first, [habit]);

    // Simulate the create having been pushed before the deletion. Without
    // this, create + delete legitimately ANNIHILATES in the queue (the
    // §2.9.2 coalescing law: an entity created and deleted entirely
    // offline must never reach the server) — which is its own behavior,
    // covered by sync_queue_test.
    await queue.complete(
      queue.operationFor(SyncEntityType.habit, habit.id)!,
    );

    await habits.softDelete(habit.id, deletedAt: fixtureNow);
    expect(await habits.watchActiveHabits().first, isEmpty);
    final op = queue.operationFor(SyncEntityType.habit, habit.id);
    expect(op, isNotNull);
    expect(op!.opType, SyncOpType.delete);
  });

  test('getById on a missing habit fails with a StorageFailure', () async {
    final result = await habits.getById('nope');

    expect(result.failureOrNull, isA<StorageFailure>());
  });

  test('watchLogsForHabit windows the completion calendar', () async {
    HabitLog log(String id, LocalDate date) => HabitLog(
          id: id,
          meta: SyncMeta.create(fixtureNow),
          habitId: 'h1',
          localDate: date,
          status: CompletionStatus.completed,
          loggedAt: fixtureNow,
        );
    await logs.upsert(log('l1', LocalDate(2026, 6, 30)));
    await logs.upsert(log('l2', LocalDate(2026, 7, 2)));
    await logs.upsert(log('l3', LocalDate(2026, 7, 9)));

    final window = await logs
        .watchLogsForHabit(
          'h1',
          from: LocalDate(2026, 7, 1),
          to: LocalDate(2026, 7, 7),
        )
        .first;

    expect(window.map((l) => l.id).toList(), ['l2']);
  });
}
