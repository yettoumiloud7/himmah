import 'package:flutter/material.dart';

/// Himmah's brand palette (README brand table — the source of truth).
///
/// Elegant and motivating, never playful: deep blue carries structure and
/// trust; gold marks progress and achievement; the near-white surface keeps
/// the interface calm.
abstract final class HimmahColors {
  /// Primary — deep blue `#1E426B`.
  static const Color deepBlue = Color(0xFF1E426B);

  /// Accent — gold `#C7A55A` (progress, achievement, highlights).
  static const Color gold = Color(0xFFC7A55A);

  /// Surface — near-white `#FAFAFA`.
  static const Color surface = Color(0xFFFAFAFA);
}

/// Material 3 themes derived from the brand palette.
///
/// Typography stays on the Material defaults for now — the platform's Arabic
/// rendering (Noto Naskh on Android) is excellent; a custom brand typeface is
/// a deliberate later polish task (requires bundling font assets).
abstract final class AppTheme {
  /// The light theme (primary experience per the PRD's calm aesthetic).
  static ThemeData light() => _build(Brightness.light);

  /// The dark theme (follows system preference).
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: HimmahColors.deepBlue,
      brightness: brightness,
    ).copyWith(
      secondary: HimmahColors.gold,
      surface: brightness == Brightness.light ? HimmahColors.surface : null,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: HimmahColors.gold,
        linearTrackColor: scheme.surfaceContainerHighest,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
    );
  }
}
