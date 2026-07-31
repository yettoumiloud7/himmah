import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:himmah/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:himmah/features/goals/presentation/screens/goal_form_screen.dart';
import 'package:himmah/features/goals/presentation/screens/goal_list_screen.dart';

/// Route paths and names (ADR-004). Slices register their routes here as
/// they ship; constants exist only for routes that are actually built —
/// no dead entries.
abstract final class AppRoutes {
  /// The goal list — the app's home.
  static const String goals = '/';

  /// Route name for [goals].
  static const String goalsName = 'goals';

  /// Goal creation.
  static const String newGoal = '/goals/new';

  /// Route name for [newGoal].
  static const String newGoalName = 'newGoal';

  /// Goal details, parameterized by `goalId`.
  static const String goalDetails = '/goals/:goalId';

  /// Route name for [goalDetails].
  static const String goalDetailsName = 'goalDetails';

  /// Builds the concrete details location for [goalId].
  static String goalDetailsPath(String goalId) => '/goals/$goalId';

  /// Goal editing, parameterized by `goalId`.
  static const String editGoal = '/goals/:goalId/edit';

  /// Route name for [editGoal].
  static const String editGoalName = 'editGoal';

  /// Builds the concrete edit location for [goalId].
  static String editGoalPath(String goalId) => '/goals/$goalId/edit';
}

/// The application router. A provider (not a global) so tests and future
/// auth-driven redirects can override or extend it.
final appRouterProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: AppRoutes.goals,
    routes: [
      GoRoute(
        path: AppRoutes.goals,
        name: AppRoutes.goalsName,
        builder: (context, state) => const GoalListScreen(),
      ),
      GoRoute(
        path: AppRoutes.newGoal,
        name: AppRoutes.newGoalName,
        builder: (context, state) => const GoalFormScreen(),
      ),
      // Declared before the parameterized details route so '/goals/new'
      // is never captured as a goalId.
      GoRoute(
        path: AppRoutes.goalDetails,
        name: AppRoutes.goalDetailsName,
        builder: (context, state) => GoalDetailsScreen(
          goalId: state.pathParameters['goalId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.editGoal,
        name: AppRoutes.editGoalName,
        builder: (context, state) => GoalFormScreen(
          goalId: state.pathParameters['goalId'],
        ),
      ),
    ],
  ),
);
