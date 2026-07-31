import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:himmah/core/domain/lifecycle.dart';
import 'package:himmah/core/router/app_router.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/presentation/goal_ui.dart';
import 'package:himmah/features/goals/presentation/providers/goal_details_providers.dart';
import 'package:himmah/features/goals/presentation/widgets/goal_activity_list.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// The goal details screen (Milestone 1, Slice 3).
///
/// Everything is live-watched, so logging a completion, archiving, or an
/// edit made on the form reflects here without a manual refresh. State
/// mapping is error-first, matching the list screen's contract.
class GoalDetailsScreen extends ConsumerWidget {
  /// Creates the screen.
  const GoalDetailsScreen({required this.goalId, super.key});

  /// The goal being viewed.
  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goal = ref.watch(goalDetailsProvider(goalId));

    if (goal.hasError) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.goalsErrorTitle)),
      );
    }
    if (!goal.hasValue) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _GoalDetailsView(goal: goal.requireValue);
  }
}

class _GoalDetailsView extends ConsumerWidget {
  const _GoalDetailsView({required this.goal});

  final Goal goal;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleDone(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(goalDetailsControllerProvider.notifier);
    final isDone = ref.read(todayGoalLogProvider(goal.id)) != null;

    final result = isDone
        ? await controller.undoToday(goal.id)
        : await controller.markTodayDone(goal.id);
    if (!context.mounted) {
      return;
    }
    _showMessage(
      context,
      switch (result.isSuccess) {
        true => isDone ? l10n.logUndone : l10n.logSaved,
        false => l10n.logFailed,
      },
    );
  }

  Future<void> _toggleArchive(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final wasArchived = goal.lifecycle == Lifecycle.archived;

    final result = await ref
        .read(goalDetailsControllerProvider.notifier)
        .toggleArchive(goal);
    if (!context.mounted) {
      return;
    }
    _showMessage(
      context,
      switch (result.isSuccess) {
        true => wasArchived ? l10n.goalUnarchived : l10n.goalArchived,
        false => l10n.archiveFailed,
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final logs = ref.watch(recentGoalLogsProvider(goal.id));
    final isDoneToday = ref.watch(todayGoalLogProvider(goal.id)) != null;
    final busy = ref.watch(goalDetailsControllerProvider).isLoading;
    final isArchived = goal.lifecycle == Lifecycle.archived;

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            onPressed: busy
                ? null
                : () => context.push(AppRoutes.editGoalPath(goal.id)),
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.edit,
          ),
          IconButton(
            onPressed: busy ? null : () => _toggleArchive(context, ref),
            icon: Icon(
              isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
            ),
            tooltip: isArchived ? l10n.unarchive : l10n.archive,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: scheme.secondaryContainer,
                    child: Icon(
                      goal.category.icon,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(goal.title, style: textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          '${goal.category.label(l10n)} · '
                          '${goal.priority.label(l10n)}',
                          style: textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isArchived) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Chip(
                    avatar: const Icon(Icons.archive_outlined, size: 18),
                    label: Text(l10n.archivedBadge),
                  ),
                ),
              ],
              if (goal.description.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(goal.description, style: textTheme.bodyMedium),
              ],
              const SizedBox(height: 24),
              _SectionHeader(l10n.sectionProgress),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: goal.progressPct / 100,
                                minHeight: 8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            l10n.goalProgress(goal.progressPct),
                            style: textTheme.labelLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: isDoneToday
                            ? OutlinedButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => _toggleDone(context, ref),
                                icon: const Icon(Icons.check_circle),
                                label: Text('${l10n.todayDone} · '
                                    '${l10n.undo}'),
                              )
                            : FilledButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => _toggleDone(context, ref),
                                icon: const Icon(Icons.check),
                                label: Text(l10n.markTodayDone),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _SectionHeader(l10n.sectionSchedule),
              Card(
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.repeat,
                      label: l10n.fieldRecurrence,
                      value: goal.recurrence.describe(l10n),
                    ),
                    _InfoRow(
                      icon: Icons.play_arrow_outlined,
                      label: l10n.fieldStartDate,
                      value: goal.startDate.isoString,
                    ),
                    _InfoRow(
                      icon: Icons.flag_outlined,
                      label: l10n.fieldDeadline,
                      value: goal.deadline?.isoString ?? l10n.noDeadline,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionHeader(l10n.sectionActivity),
              logs.hasError
                  ? Text(
                      l10n.goalsErrorTitle,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: scheme.error),
                    )
                  : GoalActivityList(logs: logs.value ?? const []),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
        subtitle: Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
}
