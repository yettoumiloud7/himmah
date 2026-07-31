import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:himmah/core/router/app_router.dart';
import 'package:himmah/features/goals/presentation/providers/goal_list_providers.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_card.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_list_states.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// The goal list — Himmah's home screen (Milestone 1, Slices 1–2).
///
/// Reads `activeGoalsProvider` and maps its `AsyncValue` onto the three
/// mandated UI states; data flows live from Hive, so the list updates the
/// instant any slice writes a goal. Content is width-constrained (640)
/// for tablet/desktop comfort while phones get full-bleed lists.
class GoalListScreen extends ConsumerWidget {
  /// Creates the screen.
  const GoalListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goals = ref.watch(activeGoalsProvider);

    // State mapping is explicit and ERROR-FIRST: `hasError` stays true
    // through reload flickers (copyWithPrevious), so the error UI is
    // sticky until a retry actually succeeds — deterministic for users
    // and tests alike.
    final Widget body;
    if (goals.hasError) {
      body = GoalListErrorState(
        onRetry: () => ref.invalidate(activeGoalsProvider),
      );
    } else if (!goals.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final items = goals.requireValue;
      body = items.isEmpty
          ? const GoalListEmptyState()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final goal = items[index];
                    return GoalCard(
                      goal: goal,
                      onTap: () => context.push(
                        AppRoutes.goalDetailsPath(goal.id),
                      ),
                    );
                  },
                ),
              ),
            );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.newGoal),
        icon: const Icon(Icons.add),
        label: Text(l10n.addGoalTooltip),
      ),
      body: body,
    );
  }
}
