import 'package:flutter/material.dart';

import 'package:himmah/features/goals/domain/entities/goal_log.dart';
import 'package:himmah/features/goals/presentation/goal_ui.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// The goal's recent completion history.
///
/// Dates render through [MaterialLocalizations], which is already
/// initialized by the app's localization delegates — no separate intl
/// date-symbol setup, and correct Arabic formatting for free.
class GoalActivityList extends StatelessWidget {
  /// Creates the activity list.
  const GoalActivityList({required this.logs, super.key});

  /// The logs to render, newest first.
  final List<GoalLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (logs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            l10n.noActivityYet,
            style: textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }

    final materialL10n = MaterialLocalizations.of(context);
    return Column(
      children: [
        for (final log in logs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(log.status.icon, color: scheme.secondary),
            title: Text(
              materialL10n.formatMediumDate(log.localDate.toUtcDateTime()),
              style: textTheme.bodyMedium,
            ),
            subtitle: Text(log.status.label(l10n)),
          ),
      ],
    );
  }
}
