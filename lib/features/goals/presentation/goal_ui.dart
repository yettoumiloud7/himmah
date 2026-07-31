/// Presentation mappings for goal enums — labels come from l10n (never
/// hardcoded), icons and colors from the theme system.
library;

import 'package:flutter/material.dart';

import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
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

/// UI mapping for the [Recurrence] union.
extension RecurrenceUi on Recurrence {
  /// A human-readable schedule description.
  ///
  /// Weekly and monthly include their parameters, so the details screen
  /// shows the real schedule rather than just its kind — including the
  /// quarterly and yearly patterns the create form does not yet offer.
  String describe(AppLocalizations l10n) => switch (this) {
        OneTimeRecurrence() => l10n.recurrenceOneTime,
        DailyRecurrence() => l10n.recurrenceDaily,
        WeeklyRecurrence(:final weekdays) => l10n.recurrenceWeeklyOn(
            (weekdays.toList()..sort())
                .map((day) => _weekdayLabel(l10n, day))
                .join('، '),
          ),
        MonthlyRecurrence(:final dayOfMonth) =>
          l10n.recurrenceMonthlyOn(dayOfMonth),
        QuarterlyRecurrence() => l10n.recurrenceQuarterly,
        YearlyRecurrence() => l10n.recurrenceYearly,
      };
}

/// The localized short name for an ISO [weekday] (1 = Monday).
String _weekdayLabel(AppLocalizations l10n, int weekday) => switch (weekday) {
      DateTime.monday => l10n.weekdayMon,
      DateTime.tuesday => l10n.weekdayTue,
      DateTime.wednesday => l10n.weekdayWed,
      DateTime.thursday => l10n.weekdayThu,
      DateTime.friday => l10n.weekdayFri,
      DateTime.saturday => l10n.weekdaySat,
      _ => l10n.weekdaySun,
    };

/// UI mapping for [CompletionStatus].
extension CompletionStatusUi on CompletionStatus {
  /// The localized display label.
  String label(AppLocalizations l10n) => switch (this) {
        CompletionStatus.completed => l10n.statusCompleted,
        CompletionStatus.partial => l10n.statusPartial,
        CompletionStatus.skipped => l10n.statusSkipped,
      };

  /// The status glyph shown in the activity list.
  IconData get icon => switch (this) {
        CompletionStatus.completed => Icons.check_circle,
        CompletionStatus.partial => Icons.timelapse,
        CompletionStatus.skipped => Icons.remove_circle_outline,
      };
}
