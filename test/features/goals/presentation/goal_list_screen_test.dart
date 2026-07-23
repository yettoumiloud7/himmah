import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/goal_metric.dart';
import 'package:himmah/features/goals/presentation/providers/goal_list_providers.dart';
import 'package:himmah/features/goals/presentation/screens/goal_list_screen.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_card.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

import '../../../helpers/test_fixtures.dart';

/// Pumps the screen inside a localized (Arabic) app with the goal stream
/// overridden — no Hive, no repository: the provider seam is the test
/// boundary, exactly as the DI design intends.
Future<void> pumpGoalList(
  WidgetTester tester, {
  required Stream<List<Goal>> Function(Ref ref) stream,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [activeGoalsProvider.overrideWith(stream)],
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GoalListScreen(),
      ),
    ),
  );
}

void main() {
  group('GoalListScreen states', () {
    testWidgets('shows the loading state before the first emission',
        (tester) async {
      final controller = StreamController<List<Goal>>();
      addTearDown(controller.close);

      await pumpGoalList(tester, stream: (ref) => controller.stream);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows the empty state (with the brand motto) for no goals',
        (tester) async {
      await pumpGoalList(tester, stream: (ref) => Stream.value(const []));
      await tester.pump();

      expect(find.text('رحلتك تبدأ بهدف'), findsOneWidget);
      expect(
        find.text('هِمّة… كل يوم خطوة نحو أفضل نسخة منك'),
        findsOneWidget,
      );
      expect(find.byType(GoalCard), findsNothing);
    });

    testWidgets('shows a card per goal, titles visible', (tester) async {
      final goals = [
        goalFixture(id: 'g1').copyWith(title: 'حفظ سورة الملك'),
        goalFixture(id: 'g2').copyWith(
          title: 'قراءة كتاب شهرياً',
          category: GoalCategory.learning,
        ),
      ];

      await pumpGoalList(tester, stream: (ref) => Stream.value(goals));
      await tester.pump();

      expect(find.byType(GoalCard), findsNWidgets(2));
      expect(find.text('حفظ سورة الملك'), findsOneWidget);
      expect(find.text('قراءة كتاب شهرياً'), findsOneWidget);
    });

    testWidgets('shows the error state when the stream fails',
        (tester) async {
      await pumpGoalList(
        tester,
        stream: (ref) => Stream.error(
          const StorageFailure(message: 'box unreadable'),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('تعذّر تحميل أهدافك'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('retry recovers: error first, data after invalidate',
        (tester) async {
      var attempts = 0;

      await pumpGoalList(
        tester,
        stream: (ref) {
          attempts++;
          return attempts == 1
              ? Stream.error(const StorageFailure(message: 'transient'))
              : Stream.value([goalFixture()]);
        },
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('تعذّر تحميل أهدافك'), findsOneWidget);

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump(); // rebuild after invalidate
      await tester.pump(); // stream emission
      await tester.pump(); // settle the data frame

      expect(find.byType(GoalCard), findsOneWidget);
      expect(find.text('تعذّر تحميل أهدافك'), findsNothing);
    });
  });

  group('GoalCard content', () {
    testWidgets('renders metric-aware progress for measurable goals',
        (tester) async {
      final measurable = goalFixture().copyWith(
        metric: GoalMetric(
          measurementType: MeasurementType.pages,
          targetValue: 100,
          currentValue: 25,
        ),
      );

      await pumpGoalList(
        tester,
        stream: (ref) => Stream.value([measurable]),
      );
      await tester.pump();

      // Arabic percent formatting from the l10n template: "25٪".
      expect(find.text('25٪'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.25);
    });

    testWidgets('lays out right-to-left under the Arabic locale',
        (tester) async {
      await pumpGoalList(
        tester,
        stream: (ref) => Stream.value([goalFixture()]),
      );
      await tester.pump();

      expect(
        Directionality.of(tester.element(find.byType(GoalCard))),
        TextDirection.rtl,
      );
    });
  });
}
