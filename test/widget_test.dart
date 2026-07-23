// Replaces the Flutter template test (which references a nonexistent
// `MyApp`). `flutter create` regenerates that template ONLY when this
// file is absent — keeping a real application-root test here prevents it
// permanently.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/app.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/presentation/providers/goal_list_providers.dart';

void main() {
  testWidgets(
      'application root boots to the Arabic empty state with the '
      'add-goal action', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeGoalsProvider.overrideWith(
            (ref) => Stream.value(const <Goal>[]),
          ),
        ],
        child: const HimmahApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('رحلتك تبدأ بهدف'), findsOneWidget);
    expect(find.text('إضافة هدف'), findsOneWidget);
  });
}
