import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:himmah/app.dart';
import 'package:himmah/core/constants/hive_type_ids.dart';
import 'package:himmah/core/di/providers.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_card.dart';
import 'package:integration_test/integration_test.dart';

/// End-to-end goal management over the **real stack**: UI → Riverpod →
/// use cases → repository → Hive on the device's own storage, plus the
/// offline sync queue. Nothing is faked.
///
/// Run with: `flutter test integration_test/goal_management_test.dart`
/// (a device or emulator must be attached).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Box<GoalDto> goalsBox;
  late LazyBox<GoalLogDto> goalLogsBox;
  late Box<SyncOperation> queueBox;

  setUpAll(() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
      Hive.registerAdapter(GoalDtoAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.goalLog)) {
      Hive.registerAdapter(GoalLogDtoAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.syncOperation)) {
      Hive.registerAdapter(SyncOperationAdapter());
    }
  });

  setUp(() async {
    // Isolated stores per test — real Hive, clean slate.
    goalsBox = await Hive.openBox<GoalDto>('it_goals');
    goalLogsBox = await Hive.openLazyBox<GoalLogDto>('it_goal_logs');
    queueBox = await Hive.openBox<SyncOperation>('it_queue');
    await goalsBox.clear();
    await goalLogsBox.clear();
    await queueBox.clear();
  });

  tearDown(() async {
    await goalsBox.close();
    await goalLogsBox.close();
    await queueBox.close();
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUidProvider.overrideWithValue('integration'),
          goalBoxProvider.overrideWithValue(goalsBox),
          goalLogBoxProvider.overrideWithValue(goalLogsBox),
          syncQueueBoxProvider.overrideWithValue(queueBox),
        ],
        child: const HimmahApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('full lifecycle: empty → create → persist → edit → delete',
      (tester) async {
    await launch(tester);

    // 1. Empty state.
    expect(find.text('رحلتك تبدأ بهدف'), findsOneWidget);
    expect(goalsBox.isEmpty, isTrue);

    // 2. Create through the FAB.
    await tester.tap(find.text('إضافة هدف'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'الحفاظ على صلاة الفجر',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // 3. Persisted to Hive and rendered live in the list.
    expect(goalsBox.length, 1);
    expect(goalsBox.values.single.title, 'الحفاظ على صلاة الفجر');
    expect(find.byType(GoalCard), findsOneWidget);

    // 4. The offline sync queue captured a create op (Database
    //    Architecture §2.9.1: local-first write, queued push).
    expect(queueBox.length, 1);
    expect(queueBox.values.single.opType, SyncOpType.create);

    // 5. Open details, log today's completion, then edit.
    await tester.tap(find.byType(GoalCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سجّل إنجاز اليوم'));
    await tester.pumpAndSettle();
    expect(goalLogsBox.length, 1, reason: 'log persisted to Hive');
    expect(find.textContaining('أُنجز اليوم'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'الفجر في المسجد',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(goalsBox.values.single.title, 'الفجر في المسجد');
    expect(find.text('الفجر في المسجد'), findsOneWidget);

    // 6. Delete it — tombstoned, not erased.
    await tester.tap(find.byType(GoalCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();

    expect(find.text('رحلتك تبدأ بهدف'), findsOneWidget);
    expect(goalsBox.length, 1, reason: 'soft delete keeps the record');
    expect(goalsBox.values.single.deletedAt, isNotNull);
  });

  testWidgets('goals survive an app restart (offline persistence)',
      (tester) async {
    await launch(tester);
    await tester.tap(find.text('إضافة هدف'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'ورد يومي');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.byType(GoalCard), findsOneWidget);

    // Tear the widget tree down and relaunch against the same box.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await launch(tester);

    expect(find.byType(GoalCard), findsOneWidget);
    expect(find.text('ورد يومي'), findsOneWidget);
  });
}
