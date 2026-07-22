import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:himmah/features/goals/presentation/providers/goal_list_providers.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_card.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_list_states.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// The goal list — Himmah's home screen (Milestone 1, Slice 1).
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTitle)),
      body: goals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => GoalListErrorState(
          onRetry: () => ref.invalidate(activeGoalsProvider),
        ),
        data: (items) => items.isEmpty
            ? const GoalListEmptyState()
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        GoalCard(goal: items[index]),
                  ),
                ),
              ),
      ),
    );
  }
}
