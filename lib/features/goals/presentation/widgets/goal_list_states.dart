import 'package:flutter/material.dart';

import 'package:himmah/core/theme/app_theme.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// The goal list's empty state — an invitation, not an absence: the brand
/// motto sets the tone. The create affordance ships with Slice 2's form,
/// so this state carries no dead buttons.
class GoalListEmptyState extends StatelessWidget {
  /// Creates the empty state.
  const GoalListEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.flag_outlined,
              size: 72,
              color: HimmahColors.gold,
            ),
            const SizedBox(height: 24),
            Text(
              l10n.goalsEmptyTitle,
              style: textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.goalsEmptySubtitle,
              style: textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// The goal list's error state with a retry action.
class GoalListErrorState extends StatelessWidget {
  /// Creates the error state.
  const GoalListErrorState({required this.onRetry, super.key});

  /// Invoked when the user taps retry.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 72, color: scheme.outline),
            const SizedBox(height: 24),
            Text(
              l10n.goalsErrorTitle,
              style: textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.goalsErrorSubtitle,
              style: textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
