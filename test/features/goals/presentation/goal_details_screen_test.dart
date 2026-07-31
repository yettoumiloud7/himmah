import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:himmah/app.dart';
import 'package:himmah/core/di/providers.dart';
import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/router/app_router.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:himmah/features/goals/presentation/screens/goal_form_screen.dart';
import 'package:himmah/features/goals/presentation/screens/goal_list_screen.dart';

import '../../../helpers/fake_goal_log_repository.dart';
import '../../../helpers/fake_goal_repository.dart';
import '../../../helpers/fixed_domain_clock.dart';
import '../../../helpers/sequential_id_generator.dart';
import '../../../helpers/test_fixtures.dart';

/// A fixed "now" so `today` is deterministic for the log use case, the
/// derived today-state, and the assertions alike.
final DateTime testNow = DateTime.utc(2026, 7, 20, 9);

/// Scrolls the details `ListView` until [finder]'s target is built and
/// on-screen. The body is a lazy list, so items below the fold on the
/// test surface are not built until scrolled to — this drives them in.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

class _Harness {
  _Harness(this.goals, this.logs);

  final FakeGoalRepository goals;
  final FakeGoalLogRepository logs;
}

/// Boots the real app with only the storage boundaries faked, then opens
/// the seeded goal's details — exercising the genuine router, providers,
/// and use cases.
///
/// Navigation goes straight to the details route rather than tapping a
/// list card, because an archived goal (a valid seed for these tests)
/// correctly never appears on the active list — there would be no card
/// to tap. The router itself is still under test.
Future<_Harness> pumpDetails(
  WidgetTester tester, {
  Goal? goal,
}) async {
  final seeded = goal ?? goalFixture(id: 'g1');
  final goalRepository = FakeGoalRepository();
  final logRepository = FakeGoalLogRepository();
  addTearDown(goalRepository.dispose);
  addTearDown(logRepository.dispose);
  goalRepository.seed([seeded]);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        goalRepositoryProvider.overrideWithValue(goalRepository),
        goalLogRepositoryProvider.overrideWithValue(logRepository),
        idGeneratorProvider.overrideWithValue(SequentialIdGenerator()),
        domainClockProvider.overrideWithValue(FixedDomainClock(testNow)),
        appRouterProvider.overrideWith(
          (ref) => GoRouter(
            initialLocation: AppRoutes.goalDetailsPath(seeded.id),
            routes: [
              GoRoute(
                path: AppRoutes.goals,
                builder: (context, state) => const GoalListScreen(),
              ),
              GoRoute(
                path: AppRoutes.goalDetails,
                builder: (context, state) => GoalDetailsScreen(
                  goalId: state.pathParameters['goalId']!,
                ),
              ),
              GoRoute(
                path: AppRoutes.editGoal,
                builder: (context, state) => GoalFormScreen(
                  goalId: state.pathParameters['goalId'],
                ),
              ),
            ],
          ),
        ),
      ],
      child: const HimmahApp(),
    ),
  );
  await tester.pumpAndSettle();

  return _Harness(goalRepository, logRepository);
}

void main() {
  group('Details rendering', () {
    testWidgets('shows the goal, its schedule, and progress sections',
        (tester) async {
      await pumpDetails(
        tester,
        goal: goalFixture(id: 'g1').copyWith(
          title: 'حفظ سورة الملك',
          description: 'وِرد المساء',
          category: GoalCategory.worship,
          progressPct: 40,
        ),
      );

      expect(find.text('حفظ سورة الملك'), findsWidgets);
      expect(find.text('وِرد المساء'), findsOneWidget);
      expect(find.text('التقدّم'), findsOneWidget);
      expect(find.text('الجدولة'), findsOneWidget);
      expect(find.text('40٪'), findsOneWidget);
      expect(find.text('يومي'), findsOneWidget);
      // The activity section is the last child of the lazy list — scroll
      // it into view before asserting its header is present.
      await scrollTo(tester, find.text('النشاط الأخير'));
      expect(find.text('النشاط الأخير'), findsOneWidget);
    });

    testWidgets('describes a weekly schedule with its day names',
        (tester) async {
      await pumpDetails(
        tester,
        goal: goalFixture(id: 'g1').copyWith(
          recurrence: Recurrence.weekly(
            weekdays: const {DateTime.monday, DateTime.thursday},
          ),
        ),
      );

      expect(find.textContaining('الإثنين'), findsOneWidget);
      expect(find.textContaining('الخميس'), findsOneWidget);
    });

    testWidgets('shows the empty activity message before any logging',
        (tester) async {
      await pumpDetails(tester);

      await scrollTo(tester, find.text('لا يوجد نشاط بعد'));
      expect(find.text('لا يوجد نشاط بعد'), findsOneWidget);
    });
  });

  group('Daily completion logging', () {
    testWidgets('marking today done records a log and flips the button',
        (tester) async {
      final harness = await pumpDetails(tester);

      await tester.tap(find.text('سجّل إنجاز اليوم'));
      await tester.pumpAndSettle();

      expect(harness.logs.live, hasLength(1));
      expect(harness.logs.live.single.goalId, 'g1');
      expect(find.text('تم تسجيل الإنجاز'), findsOneWidget);
      expect(find.textContaining('أُنجز اليوم'), findsOneWidget);
      expect(find.text('سجّل إنجاز اليوم'), findsNothing);
    });

    testWidgets('the new entry appears in recent activity', (tester) async {
      await pumpDetails(tester);

      await tester.tap(find.text('سجّل إنجاز اليوم'));
      await tester.pumpAndSettle();

      await scrollTo(tester, find.text('مكتمل'));
      expect(find.text('لا يوجد نشاط بعد'), findsNothing);
      expect(find.text('مكتمل'), findsOneWidget);
    });

    testWidgets('undo withdraws the entry and restores the action',
        (tester) async {
      final harness = await pumpDetails(tester);
      await tester.tap(find.text('سجّل إنجاز اليوم'));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('أُنجز اليوم'));
      await tester.pumpAndSettle();

      expect(harness.logs.live, isEmpty);
      expect(find.text('تم التراجع عن التسجيل'), findsOneWidget);
      expect(find.text('سجّل إنجاز اليوم'), findsOneWidget);
    });

    testWidgets('a logging failure surfaces a message and records nothing',
        (tester) async {
      final harness = await pumpDetails(tester);
      harness.logs.failNextWith = const StorageFailure(message: 'disk');

      await tester.tap(find.text('سجّل إنجاز اليوم'));
      await tester.pumpAndSettle();

      expect(find.text('تعذّر التسجيل. حاول مرة أخرى.'), findsOneWidget);
      expect(harness.logs.live, isEmpty);
    });
  });

  group('Archive', () {
    testWidgets('archiving marks the goal and shows the badge',
        (tester) async {
      final harness = await pumpDetails(tester);

      await tester.tap(find.byIcon(Icons.archive_outlined));
      await tester.pumpAndSettle();

      expect(harness.goals.active, isEmpty, reason: 'left the active list');
      expect(harness.goals.live.single.lifecycle, Lifecycle.archived);
      expect(find.text('تمت أرشفة الهدف'), findsOneWidget);
      expect(find.text('مؤرشف'), findsOneWidget);
    });

    testWidgets('unarchiving restores the goal to the active list',
        (tester) async {
      final harness = await pumpDetails(
        tester,
        goal: goalFixture(id: 'g1').copyWith(lifecycle: Lifecycle.archived),
      );
      expect(find.text('مؤرشف'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.unarchive_outlined));
      await tester.pumpAndSettle();

      expect(harness.goals.active, hasLength(1));
      expect(find.text('تمت استعادة الهدف'), findsOneWidget);
      expect(find.text('مؤرشف'), findsNothing);
    });

    testWidgets('an archive failure surfaces a message and changes nothing',
        (tester) async {
      final harness = await pumpDetails(tester);
      harness.goals.failNextWith = const StorageFailure(message: 'disk');

      await tester.tap(find.byIcon(Icons.archive_outlined));
      await tester.pumpAndSettle();

      expect(find.text('تعذّرت العملية. حاول مرة أخرى.'), findsOneWidget);
      expect(harness.goals.active, hasLength(1));
    });
  });

  group('Navigation', () {
    testWidgets('the edit action opens the form prefilled', (tester) async {
      await pumpDetails(
        tester,
        goal: goalFixture(id: 'g1').copyWith(title: 'قراءة القرآن'),
      );

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(find.text('تعديل الهدف'), findsOneWidget);
      expect(find.text('قراءة القرآن'), findsWidgets);
    });

    testWidgets('an edit made on the form reflects live on details',
        (tester) async {
      await pumpDetails(tester);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'عنوان محدّث');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      // Back on details, watching the same goal.
      expect(find.text('عنوان محدّث'), findsWidgets);
    });
  });
}
