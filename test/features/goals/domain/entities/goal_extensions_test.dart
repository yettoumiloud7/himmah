import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/difficulty.dart';
import 'package:himmah/core/domain/energy_level.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_dependency.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_template.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 8);
  final start = LocalDate(2026, 7, 6);

  Goal buildGoal() => Goal(
        id: 'g1',
        meta: SyncMeta.create(now),
        title: 'Memorize Surah Al-Mulk',
        category: GoalCategory.worship,
        recurrence: const Recurrence.daily(),
        startDate: LocalDate(2026, 1, 1),
      );

  group('Goal planning extensions', () {
    test('planning fields are optional and default-safe (additive)', () {
      final goal = buildGoal();

      expect(goal.difficulty, isNull);
      expect(goal.energyLevel, isNull);
      expect(goal.estimatedDuration, isNull);
      expect(goal.searchKeywords, isEmpty);
      expect(goal.dependencies, isEmpty);
      expect(goal.metadata, isEmpty);
      expect(goal.hasDependencies, isFalse);
    });

    test('estimated duration must be positive when present', () {
      expect(
        buildGoal()
            .copyWith(estimatedDuration: const Duration(minutes: 20))
            .estimatedDuration!
            .inMinutes,
        20,
      );
      expect(
        () => buildGoal().copyWith(estimatedDuration: Duration.zero),
        throwsA(isA<AssertionError>()),
      );
    });

    test('search keywords reject blanks', () {
      expect(
        buildGoal().copyWith(searchKeywords: const ['quran', 'hifz'])
            .searchKeywords,
        hasLength(2),
      );
      expect(
        () => buildGoal().copyWith(searchKeywords: const ['quran', '  ']),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a goal cannot depend on itself; other dependencies are fine', () {
      final valid = buildGoal().copyWith(
        dependencies: [
          GoalDependency(
            prerequisiteGoalId: 'g0',
            note: 'finish tajweed basics first',
          ),
        ],
      );
      expect(valid.hasDependencies, isTrue);

      expect(
        () => buildGoal().copyWith(
          dependencies: [GoalDependency(prerequisiteGoalId: 'g1')],
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('metadata is a schemaless extension point', () {
      final goal = buildGoal().copyWith(
        metadata: const {'ai.suggestedBy': 'v1', 'plan.week': 3},
      );

      expect(goal.metadata['plan.week'], 3);
    });
  });

  group('Milestone enrichment (the GoalMilestone concept)', () {
    test('carries targetDate, note, and completedAt additively', () {
      final milestone = Milestone(
        id: 'm1',
        title: 'First 10 verses',
        isDone: true,
        targetDate: start,
        note: 'with tajweed review',
        completedAt: now,
      );

      expect(milestone.targetDate, start);
      expect(milestone.completedAt, now);
    });

    test('a completion instant implies done', () {
      expect(
        () => Milestone(id: 'm1', title: 'x', completedAt: now),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('GoalTemplate', () {
    GoalTemplate buildTemplate() => GoalTemplate(
        id: 't1',
        meta: SyncMeta.create(now),
        name: 'Daily Quran Reading',
        description: 'One juz section per day',
        category: GoalCategory.worship,
        recurrence: const Recurrence.daily(),
        difficulty: Difficulty.moderate,
        energyLevel: EnergyLevel.medium,
        estimatedDuration: const Duration(minutes: 30),
        tagIds: const ['tag-quran'],
        searchKeywords: const ['quran', 'tilawah'],
        metadata: const {'source': 'user'},
        colorHex: '#C7A55A',
        icon: 'quran',
      );

    test('instantiate copies configuration onto a fresh goal', () {
      final freshMeta = SyncMeta.create(now);
      final milestones = [Milestone(id: 'nm1', title: 'Juz 1')];

      final goal = buildTemplate().instantiate(
        goalId: 'g-new',
        meta: freshMeta,
        startDate: start,
        milestones: milestones,
      );

      expect(goal.id, 'g-new');
      expect(goal.title, 'Daily Quran Reading');
      expect(goal.category, GoalCategory.worship);
      expect(goal.startDate, start);
      expect(goal.milestones, milestones);
      expect(goal.estimatedDuration, const Duration(minutes: 30));
      expect(goal.searchKeywords, const ['quran', 'tilawah']);
      expect(goal.colorHex, '#C7A55A');
    });

    test('instantiation starts per-goal state pristine — a template is '
        'configuration, never a snapshot', () {
      final goal = buildTemplate().instantiate(
        goalId: 'g-new',
        meta: SyncMeta.create(now),
        startDate: start,
      );

      expect(goal.progressPct, 0);
      expect(goal.shareScope, ShareScope.private);
      expect(goal.sharedWith, isEmpty);
      expect(goal.dependencies, isEmpty);
      expect(goal.isDueOn(start), isTrue);
    });

    test('template invariants mirror goal invariants', () {
      expect(
        () => buildTemplate().copyWith(name: ' '),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => buildTemplate().copyWith(estimatedDuration: Duration.zero),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => buildTemplate().copyWith(searchKeywords: const [' ']),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
