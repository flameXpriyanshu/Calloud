import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';
import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Builds the app-wide Material themes (light and dark) from the colour, font and spacing files.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppPalette.light);

  static ThemeData dark() => _build(Brightness.dark, AppPalette.dark);

  /// One recipe for both themes, so they only differ in their colours.
  static ThemeData _build(Brightness brightness, AppPalette palette) {
    final text = AppTextStyles(palette);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: palette.accent,
      error: AppColors.reject,
      surface: palette.surface,
      onSurface: palette.textPrimary,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusMd));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [palette],
      fontFamily: AppFonts.family,
      scaffoldBackgroundColor: palette.background,
      textTheme: text.textTheme,
      dividerColor: palette.divider,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.headline,
        iconTheme: IconThemeData(color: palette.textPrimary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.primarySoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(text.buttonSmall),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: text.button,
          shape: shape,
          minimumSize: Size(0, AppSpacing.buttonHeight),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: text.buttonSmall,
          shape: shape,
          minimumSize: Size(0, AppSpacing.buttonHeight),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: text.button)),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          textStyle: text.buttonSmall,
          foregroundColor: palette.textSecondary,
          selectedForegroundColor: palette.accent,
          selectedBackgroundColor: palette.primarySoft,
          side: BorderSide(color: palette.divider),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.title,
        contentTextStyle: text.bodySecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusXl)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.snackBackground,
        contentTextStyle: text.body.copyWith(color: Colors.white),
        shape: shape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        hintStyle: text.bodySecondary,
        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          borderSide: BorderSide.none,
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: text.listTitle,
        subtitleTextStyle: text.listSubtitle,
        iconColor: palette.textSecondary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? palette.switchOn : null,
        ),
      ),
    );
  }
}
