import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/app.dart';
import 'package:himmah/core/di/providers.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_card.dart';

import '../../../helpers/fake_goal_log_repository.dart';
import '../../../helpers/fake_goal_repository.dart';
import '../../../helpers/fixed_domain_clock.dart';
import '../../../helpers/sequential_id_generator.dart';
import '../../../helpers/test_fixtures.dart';

/// Boots the real app (router, theme, Arabic locale) with only the
/// storage boundary faked — so these flows exercise the genuine
/// navigation, use cases, and validation stack.
Future<FakeGoalRepository> pumpApp(
  WidgetTester tester, {
  FakeGoalRepository? repository,
}) async {
  final goals = repository ?? FakeGoalRepository();
  final logs = FakeGoalLogRepository();
  addTearDown(goals.dispose);
  addTearDown(logs.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        goalRepositoryProvider.overrideWithValue(goals),
        // Details (reachable from the list) watches the log stream.
        goalLogRepositoryProvider.overrideWithValue(logs),
        idGeneratorProvider.overrideWithValue(SequentialIdGenerator()),
        domainClockProvider.overrideWithValue(
          FixedDomainClock(DateTime.utc(2026, 7, 20, 9)),
        ),
      ],
      child: const HimmahApp(),
    ),
  );
  await tester.pumpAndSettle();
  return goals;
}

/// Card tap now opens details (Slice 3); the form is one step further in.
Future<void> openEditForm(WidgetTester tester) async {
  await tester.tap(find.byType(GoalCard));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
}

Future<void> openCreateForm(WidgetTester tester) async {
  await tester.tap(find.text('إضافة هدف'));
  await tester.pumpAndSettle();
}

void main() {
  group('Create goal', () {
    testWidgets('the FAB opens the create form', (tester) async {
      await pumpApp(tester);

      await openCreateForm(tester);

      expect(find.text('هدف جديد'), findsOneWidget);
      expect(find.text('عنوان الهدف'), findsWidgets);
    });

    testWidgets('an empty title blocks submission and shows the error',
        (tester) async {
      final repository = await pumpApp(tester);
      await openCreateForm(tester);

      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(find.text('العنوان مطلوب'), findsOneWidget);
      expect(repository.active, isEmpty);
      expect(
        find.text('هدف جديد'),
        findsOneWidget,
        reason: 'stays on the form',
      );
    });

    testWidgets('a whitespace-only title is rejected (domain would assert)',
        (tester) async {
      final repository = await pumpApp(tester);
      await openCreateForm(tester);

      await tester.enterText(find.byType(TextFormField).first, '    ');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(find.text('العنوان مطلوب'), findsOneWidget);
      expect(repository.active, isEmpty);
    });

    testWidgets('a valid goal saves, returns to the list, and appears',
        (tester) async {
      final repository = await pumpApp(tester);
      await openCreateForm(tester);

      await tester.enterText(
        find.byType(TextFormField).first,
        'حفظ سورة الملك',
      );
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(repository.active, hasLength(1));
      final saved = repository.active.single;
      expect(saved.title, 'حفظ سورة الملك');
      expect(saved.category, GoalCategory.worship);
      expect(saved.priority, GoalPriority.medium);
      // Back on the list, rendering the new goal live from the stream.
      expect(find.text('أهدافي'), findsOneWidget);
      expect(find.byType(GoalCard), findsOneWidget);
      expect(find.text('تم حفظ الهدف'), findsOneWidget);
    });

    testWidgets('the title is trimmed before it reaches the domain',
        (tester) async {
      final repository = await pumpApp(tester);
      await openCreateForm(tester);

      await tester.enterText(
        find.byType(TextFormField).first,
        '  قراءة يومية  ',
      );
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(repository.active.single.title, 'قراءة يومية');
    });

    testWidgets('weekly recurrence requires at least one weekday',
        (tester) async {
      final repository = await pumpApp(tester);
      await openCreateForm(tester);
      await tester.enterText(find.byType(TextFormField).first, 'صيام');

      await tester.ensureVisible(find.text('أسبوعي'));
      await tester.tap(find.text('أسبوعي'));
      await tester.pumpAndSettle();
      // Monday is preselected — clear it to leave the set empty.
      await tester.ensureVisible(find.text('الإثنين'));
      await tester.tap(find.text('الإثنين'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(find.text('اختر يوماً واحداً على الأقل'), findsOneWidget);
      expect(repository.active, isEmpty);
    });

    testWidgets('weekly recurrence saves the chosen weekdays',
        (tester) async {
      final repository = await pumpApp(tester);
      await openCreateForm(tester);
      await tester.enterText(find.byType(TextFormField).first, 'صيام');

      await tester.ensureVisible(find.text('أسبوعي'));
      await tester.tap(find.text('أسبوعي'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('الخميس'));
      await tester.tap(find.text('الخميس'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      final recurrence = repository.active.single.recurrence;
      expect(recurrence, isA<WeeklyRecurrence>());
      expect(
        (recurrence as WeeklyRecurrence).weekdays,
        {DateTime.monday, DateTime.thursday},
      );
    });

    testWidgets('a save failure keeps the user on the form with a message',
        (tester) async {
      final repository = await pumpApp(tester);
      repository.failNextWith = const StorageFailure(message: 'disk full');
      await openCreateForm(tester);

      await tester.enterText(find.byType(TextFormField).first, 'هدف');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(find.text('تعذّر الحفظ. حاول مرة أخرى.'), findsOneWidget);
      expect(find.text('هدف جديد'), findsOneWidget);
      expect(repository.active, isEmpty);
    });
  });

  group('Edit goal', () {
    testWidgets('reaching edit through details prefills the form',
        (tester) async {
      final repository = FakeGoalRepository()
        ..seed([
          goalFixture(id: 'g1').copyWith(
            title: 'قراءة القرآن',
            category: GoalCategory.learning,
            priority: GoalPriority.high,
          ),
        ]);
      await pumpApp(tester, repository: repository);

      await openEditForm(tester);

      expect(find.text('تعديل الهدف'), findsOneWidget);
      expect(find.text('قراءة القرآن'), findsWidgets);
    });

    testWidgets('editing the title persists and propagates', (tester) async {
      final repository = FakeGoalRepository()
        ..seed([goalFixture(id: 'g1').copyWith(title: 'قديم')]);
      await pumpApp(tester, repository: repository);
      await openEditForm(tester);

      await tester.enterText(find.byType(TextFormField).first, 'جديد');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(repository.active.single.title, 'جديد');
      expect(
        repository.active.single.id,
        'g1',
        reason: 'editing must not mint a new identity',
      );
      expect(find.text('جديد'), findsWidgets);
    });
  });

  group('Delete goal', () {
    Future<FakeGoalRepository> openEditForSeededGoal(
      WidgetTester tester,
    ) async {
      final repository = FakeGoalRepository()
        ..seed([goalFixture(id: 'g1').copyWith(title: 'هدف قابل للحذف')]);
      await pumpApp(tester, repository: repository);
      await openEditForm(tester);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      return repository;
    }

    testWidgets('cancelling the dialog keeps the goal', (tester) async {
      final repository = await openEditForSeededGoal(tester);

      expect(find.text('حذف الهدف؟'), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      expect(repository.active, hasLength(1));
      expect(find.text('تعديل الهدف'), findsOneWidget);
    });

    testWidgets('confirming tombstones the goal and returns to an empty '
        'list', (tester) async {
      final repository = await openEditForSeededGoal(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
      await tester.pumpAndSettle();

      expect(repository.active, isEmpty);
      expect(find.text('تم حذف الهدف'), findsOneWidget);
      expect(find.byType(GoalCard), findsNothing);
      expect(find.text('رحلتك تبدأ بهدف'), findsOneWidget);
    });
  });
}
