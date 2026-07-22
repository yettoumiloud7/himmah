/// Presentation mappings for goal enums — labels come from l10n (never
/// hardcoded), icons and colors from the theme system.
library;

import 'package:flutter/material.dart';

import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';


/// UI mapping for [GoalCategory].
extension GoalCategoryUi on GoalCategory {
  /// The localized display label.
  String label(AppLocalizations l10n) => switch (this) {
        GoalCategory.worship => l10n.categoryWorship,
        GoalCategory.learning => l10n.categoryLearning,
        GoalCategory.health => l10n.categoryHealth,
        GoalCategory.career => l10n.categoryCareer,
        GoalCategory.relationships => l10n.categoryRelationships,
        GoalCategory.personalGrowth => l10n.categoryPersonalGrowth,
        GoalCategory.productivity => l10n.categoryProductivity,
      };

  /// The category glyph.
  IconData get icon => switch (this) {
        GoalCategory.worship => Icons.mosque_outlined,
        GoalCategory.learning => Icons.menu_book_outlined,
        GoalCategory.health => Icons.favorite_outline,
        GoalCategory.career => Icons.work_outline,
        GoalCategory.relationships => Icons.people_outline,
        GoalCategory.personalGrowth => Icons.self_improvement_outlined,
        GoalCategory.productivity => Icons.bolt_outlined,
      };
}

/// UI mapping for [GoalPriority].
extension GoalPriorityUi on GoalPriority {
  /// The localized display label.
  String label(AppLocalizations l10n) => switch (this) {
        GoalPriority.high => l10n.priorityHigh,
        GoalPriority.medium => l10n.priorityMedium,
        GoalPriority.low => l10n.priorityLow,
      };

  /// The priority indicator color within [scheme].
  Color color(ColorScheme scheme) => switch (this) {
        GoalPriority.high => scheme.error,
        GoalPriority.medium => scheme.secondary,
        GoalPriority.low => scheme.outline,
      };
}
