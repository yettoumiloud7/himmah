import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:himmah/core/router/app_router.dart';
import 'package:himmah/core/theme/app_theme.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// The Himmah application root: Material 3 brand theme, GoRouter, and
/// Arabic-first localization (Arabic is the template locale; the device
/// locale is honored when supported, falling back to Arabic).
class HimmahApp extends ConsumerWidget {
  /// Creates the app root.
  const HimmahApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      routerConfig: ref.watch(appRouterProvider),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ar'),
      debugShowCheckedModeBanner: false,
    );
  }
}
