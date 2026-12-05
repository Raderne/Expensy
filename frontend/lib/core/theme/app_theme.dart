import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_palette.dart';

/// Builds the app's single (dark, Color Block) [ThemeData] from design tokens.
class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    const palette = AppPalette.dark;
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final colorScheme = const ColorScheme.dark().copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.accent,
      onSecondary: AppColors.onAccent,
      surface: palette.surface,
      onSurface: palette.ink,
      error: AppColors.danger,
      onError: AppColors.onBlock,
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        base.textTheme,
      ).apply(bodyColor: palette.ink, displayColor: palette.ink),
      dividerColor: palette.border,
      splashFactory: InkSparkle.splashFactory,
      extensions: const [palette],
    );
  }
}
