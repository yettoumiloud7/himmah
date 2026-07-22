import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/app.dart';
import 'package:himmah/features/goals/presentation/providers/goal_list_providers.dart';
import 'package:himmah/features/goals/presentation/screens/goal_list_screen.dart';

import 'helpers/test_fixtures.dart';

void main() {
  testWidgets(
      'HimmahApp boots: router resolves home, Arabic title renders, '
      'the goal list shows live data', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeGoalsProvider.overrideWith(
            (ref) => Stream.value([goalFixture()]),
          ),
        ],
        child: const HimmahApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(GoalListScreen), findsOneWidget);
    expect(find.text('أهدافي'), findsOneWidget);
    expect(find.text('Read Quran daily'), findsOneWidget);
  });
}
