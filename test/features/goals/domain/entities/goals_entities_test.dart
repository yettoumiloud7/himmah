import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/share_scope.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/category.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_comment.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/domain/entities/milestone.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';

void main() {
  final now = DateTime.utc(2026, 7, 3, 8);
  final today = LocalDate(2026, 7, 3);

  Goal buildGoal() => Goal(
        id: 'g1',
        meta: SyncMeta.create(now),
        title: 'Read Quran daily',
        category: GoalCategory.worship,
        recurrence: const Recurrence.daily(),
        startDate: LocalDate(2026, 1, 1),
      );

  group('Goal invariants', () {
    test('rejects a blank title and out-of-range progress', () {
      expect(
        () => buildGoal().copyWith(title: '  '),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => buildGoal().copyWith(progressPct: 101),
        throwsA(isA<AssertionError>()),
      );
    });

    test('rejects a deadline before the start date', () {
      expect(
        () => buildGoal().copyWith(deadline: LocalDate(2025, 12, 31)),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a private goal cannot carry sharedWith (high-stakes coupling)',
        () {
      expect(
        () => buildGoal().copyWith(sharedWith: const ['partnerUid']),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('Goal derived state', () {
    test('isShared requires shared scope AND at least one partner', () {
      final goal = buildGoal();

      expect(goal.isShared, isFalse);
      expect(
        goal.copyWith(shareScope: ShareScope.shared).isShared,
        isFalse,
      );
      expect(
        goal
            .copyWith(
              shareScope: ShareScope.shared,
              sharedWith: const ['partnerUid'],
            )
            .isShared,
        isTrue,
      );
    });

    test('isDueOn delegates to the recurrence anchored at startDate', () {
      expect(buildGoal().isDueOn(today), isTrue);
      expect(
        buildGoal()
            .copyWith(recurrence: const Recurrence.oneTime())
            .isDueOn(today),
        isFalse,
      );
    });

    test('milestoneProgress distinguishes "none" from "0%"', () {
      expect(buildGoal().milestoneProgress, isNull);

      final withMilestones = buildGoal().copyWith(
        milestones: [
          Milestone(id: 'm1', title: 'Juz 1', isDone: true),
          Milestone(id: 'm2', title: 'Juz 2'),
        ],
      );
      expect(withMilestones.milestoneProgress, 0.5);
    });
  });

  group('GoalLog status↔percentage law', () {
    GoalLog log(CompletionStatus status, int pct, {String? reason}) =>
        GoalLog(
          id: 'l1',
          meta: SyncMeta.create(now),
          goalId: 'g1',
          localDate: today,
          status: status,
          completionPct: pct,
          skipReason: reason,
          loggedAt: now,
        );

    test('completed is exactly 100', () {
      expect(log(CompletionStatus.completed, 100).completionPct, 100);
      expect(
        () => log(CompletionStatus.completed, 90),
        throwsA(isA<AssertionError>()),
      );
    });

    test('partial is 1–99', () {
      expect(log(CompletionStatus.partial, 50).completionPct, 50);
      expect(
        () => log(CompletionStatus.partial, 100),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => log(CompletionStatus.partial, 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('skipped is 0 and is the only status carrying a reason', () {
      expect(
        log(CompletionStatus.skipped, 0, reason: 'traveling').skipReason,
        'traveling',
      );
      expect(
        () => log(CompletionStatus.completed, 100, reason: 'x'),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('GoalComment & Category invariants', () {
    test('a comment needs a body', () {
      expect(
        () => GoalComment(
          id: 'c1',
          meta: SyncMeta.create(now),
          goalId: 'g1',
          authorUid: 'partner',
          body: '   ',
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a custom category maps onto a structural KPI dimension', () {
      final category = Category(
        id: 'cat1',
        meta: SyncMeta.create(now),
        name: 'Quran Circle',
        dimension: GoalCategory.worship,
      );

      expect(category.dimension, GoalCategory.worship);
      expect(
        () => category.copyWith(name: ''),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
