import 'package:flutter/material.dart';

import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/presentation/goal_ui.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// One goal in the list: category glyph, title, category label, priority
/// dot, and a progress bar (metric-aware). Direction-safe throughout —
/// only `Directional` geometry, so Arabic RTL is first-class.
class GoalCard extends StatelessWidget {
  /// Creates the card.
  const GoalCard({required this.goal, super.key, this.onTap});

  /// The goal to render.
  final Goal goal;

  /// Tap handler (detail navigation arrives with Slice 3).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // Metric-aware progress: measurable goals report their metric's
    // strategy-aware percentage; completion goals report progressPct.
    final pct = goal.metric?.progressPct ?? goal.progressPct;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            goal.title,
                            style: textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          label: goal.priority.label(l10n),
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: goal.priority.color(scheme),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goal.category.label(l10n),
                      style: textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct / 100,
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.goalProgress(pct),
                          style: textTheme.labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
