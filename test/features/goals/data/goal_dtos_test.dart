import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/data/models/goal_comment_dto.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/data/models/goal_template_dto.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_comment.dart';
import 'package:himmah/features/goals/domain/entities/goal_dependency.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric_strategy.dart';
import 'package:himmah/features/goals/domain/entities/goal_template.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

void main() {
  final now = DateTime.utc(2026, 7, 6, 9, 15, 30);

  /// A goal exercising every field, including the envelope.
  Goal fullGoal() => Goal(
        id: 'g-full',
        meta: SyncMeta(
          createdAt: now,
          updatedAt: now.add(const Duration(minutes: 5)),
          serverUpdatedAt: now.add(const Duration(minutes: 6)),
          version: 2,
        ),
        title: 'Memorize Surah Al-Mulk',
        description: 'Evening memorization block',
        category: GoalCategory.worship,
        priority: GoalPriority.high,
        recurrence:
            Recurrence.weekly(weekdays: const {DateTime.monday, 4}),
        startDate: LocalDate(2026, 1, 5),
        deadline: LocalDate(2026, 12, 31),
        progressPct: 40,
        shareScope: ShareScope.shared,
        sharedWith: const ['partner-uid'],
        relatedGoalIds: const ['g-tajweed'],
        milestones: [
          Milestone(
            id: 'm1',
            title: 'First 10 verses',
            isDone: true,
            targetDate: LocalDate(2026, 2, 1),
            completedAt: now,
          ),
        ],
        tagIds: const ['tag-quran'],
        colorHex: '#C7A55A',
        icon: 'quran',
        difficulty: Difficulty.moderate,
        energyLevel: EnergyLevel.high,
        estimatedDuration: const Duration(minutes: 30),
        searchKeywords: const ['quran', 'hifz'],
        dependencies: [
          GoalDependency(prerequisiteGoalId: 'g-tajweed'),
        ],
        metric: GoalMetric(
          measurementType: MeasurementType.pages,
          targetValue: 12,
          currentValue: 5,
          strategy: GoalMetricStrategy.accumulated(),
          sampleCount: 5,
        ),
        metadata: const {'ai.plan': 'v1', 'week': 3},
      );

  group('Domain ↔ DTO ↔ JSON round-trips', () {
    test('Goal survives the full loop with every field intact', () {
      final goal = fullGoal();

      final viaJson =
          GoalDto.fromJson(GoalDto.fromDomain(goal).toJson()).toDomain();

      expect(viaJson, goal);
    });

    test('the wire envelope uses Database Architecture key names', () {
      final json = GoalDto.fromDomain(fullGoal()).toJson();

      expect(json['v'], 2);
      expect(json.containsKey('updatedAt'), isTrue);
      expect(json.containsKey('clientUpdatedAt'), isTrue);
      expect(json.containsKey('serverUpdatedAt'), isFalse);
    });

    test('GoalLog round-trips including the measured fact', () {
      final log = GoalLog(
        id: 'l1',
        meta: SyncMeta.create(now),
        goalId: 'g-full',
        localDate: LocalDate(2026, 7, 6),
        status: CompletionStatus.partial,
        completionPct: 60,
        measuredValue: 7,
        loggedAt: now,
      );

      expect(
        GoalLogDto.fromJson(GoalLogDto.fromDomain(log).toJson()).toDomain(),
        log,
      );
    });

    test('GoalComment and GoalTemplate round-trip', () {
      final comment = GoalComment(
        id: 'c1',
        meta: SyncMeta.create(now),
        goalId: 'g-full',
        authorUid: 'partner-uid',
        body: 'Ma sha Allah, keep going!',
      );
      final template = GoalTemplate(
        id: 't1',
        meta: SyncMeta.create(now),
        name: 'Ramadan reading plan',
        category: GoalCategory.worship,
        recurrence: const Recurrence.daily(),
        metric: GoalMetric(
          measurementType: MeasurementType.pages,
          targetValue: 20,
        ),
        defaultMilestones: [Milestone(id: 'tm1', title: 'Juz 1')],
      );

      expect(
        GoalCommentDto.fromJson(
          GoalCommentDto.fromDomain(comment).toJson(),
        ).toDomain(),
        comment,
      );
      expect(
        GoalTemplateDto.fromJson(
          GoalTemplateDto.fromDomain(template).toJson(),
        ).toDomain(),
        template,
      );
    });
  });

  group('Hive adapters (real binary round-trip)', () {
    late Box<GoalDto> box;

    setUpAll(() async {
      Hive.init(
        Directory.systemTemp.createTempSync('himmah_goal_dtos').path,
      );
      Hive
        ..registerAdapter(GoalDtoAdapter())
        ..registerAdapter(GoalTemplateDtoAdapter());
      box = await Hive.openBox<GoalDto>('goal_dtos_test');
    });

    tearDownAll(() => Hive.close());

    test('GoalDto survives the binary round-trip byte-faithfully',
        () async {
      final dto = GoalDto.fromDomain(fullGoal());

      await box.put(dto.id, dto);
      final read = box.get(dto.id);

      expect(read, isNotNull);
      expect(read!.toJson(), dto.toJson());
      expect(read.toDomain(), fullGoal());
    });

    test('GoalTemplateDto survives the binary round-trip', () async {
      final template = GoalTemplate(
        id: 't-bin',
        meta: SyncMeta.create(now),
        name: 'Binary check',
        category: GoalCategory.learning,
        recurrence: const Recurrence.monthly(dayOfMonth: 15),
      );
      final dto = GoalTemplateDto.fromDomain(template);
      final templates =
          await Hive.openBox<GoalTemplateDto>('template_dtos_test');

      await templates.put(dto.id, dto);

      expect(templates.get(dto.id)!.toDomain(), template);
    });
  });
}
