import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:himmah/features/goals/presentation/screens/goal_list_screen.dart';

/// Route paths and names (ADR-004). Slices register their routes here as
/// they ship; constants exist only for routes that are actually built —
/// no dead entries.
abstract final class AppRoutes {
  /// The goal list — the app's home.
  static const String goals = '/';

  /// Route name for [goals].
  static const String goalsName = 'goals';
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
    ],
  ),
);
