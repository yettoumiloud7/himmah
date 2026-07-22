import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/habits/data/models/habit_dto.dart';
import 'package:himmah/features/habits/data/models/habit_log_dto.dart';
import 'package:himmah/features/habits/domain/entities/habit.dart';
import 'package:himmah/features/habits/domain/entities/habit_frequency.dart';
import 'package:himmah/features/habits/domain/entities/habit_log.dart';

void main() {
  final now = DateTime.utc(2026, 7, 6, 6);

  Habit fullHabit() => Habit(
        id: 'h-full',
        meta: SyncMeta.create(now),
        title: 'Gym session',
        description: '45 minutes strength',
        goalId: 'g-health',
        frequency: HabitFrequency.weekly,
        targetPerPeriod: 3,
        preferredWeekdays: const {DateTime.saturday, DateTime.monday},
        shareScope: ShareScope.shared,
        sharedWith: const ['partner-uid'],
        tagIds: const ['tag-fitness'],
        estimatedDuration: const Duration(minutes: 45),
        searchKeywords: const ['gym', 'strength'],
        metadata: const {'ai.bestTime': 'evening'},
      );

  group('Domain ↔ DTO ↔ JSON round-trips', () {
    test('Habit survives the full loop', () {
      final habit = fullHabit();

      expect(
        HabitDto.fromJson(HabitDto.fromDomain(habit).toJson()).toDomain(),
        habit,
      );
    });

    test('HabitLog survives the full loop', () {
      final log = HabitLog(
        id: 'hl1',
        meta: SyncMeta.create(now),
        habitId: 'h-full',
        localDate: LocalDate(2026, 7, 6),
        status: CompletionStatus.completed,
        loggedAt: now,
      );

      expect(
        HabitLogDto.fromJson(HabitLogDto.fromDomain(log).toJson())
            .toDomain(),
        log,
      );
    });
  });

  group('Hive adapter (real binary round-trip)', () {
    setUpAll(() {
      Hive.init(
        Directory.systemTemp.createTempSync('himmah_habit_dtos').path,
      );
      Hive
        ..registerAdapter(HabitDtoAdapter())
        ..registerAdapter(HabitLogDtoAdapter());
    });

    tearDownAll(() => Hive.close());

    test('HabitDto and HabitLogDto survive the binary round-trip',
        () async {
      final habits = await Hive.openBox<HabitDto>('habit_dtos_test');
      final logs = await Hive.openLazyBox<HabitLogDto>('habit_logs_test');
      final habitDto = HabitDto.fromDomain(fullHabit());
      final logDto = HabitLogDto.fromDomain(
        HabitLog(
          id: 'hl-bin',
          meta: SyncMeta.create(now),
          habitId: 'h-full',
          localDate: LocalDate(2026, 7, 6),
          status: CompletionStatus.skipped,
          completionPct: 0,
          skipReason: 'traveling',
          loggedAt: now,
        ),
      );

      await habits.put(habitDto.id, habitDto);
      await logs.put(logDto.id, logDto);

      expect(habits.get(habitDto.id)!.toDomain(), fullHabit());
      expect((await logs.get(logDto.id))!.toJson(), logDto.toJson());
    });
  });
}
