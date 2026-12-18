import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';
import 'app_palette.dart';

/// Every text style in the app; screens use these instead of making their own.
///
/// Built from the current theme's [AppPalette], so text is dark in the light theme and light in the
/// dark theme. Widgets get it with `context.text` (for example `context.text.caption`).
class AppTextStyles {
  const AppTextStyles(this._palette);

  final AppPalette _palette;

  TextStyle get _base => TextStyle(fontFamily: AppFonts.family, color: _palette.textPrimary);

  // Page and section titles
  TextStyle get headline => _base.copyWith(fontSize: AppFontSize.headline, fontWeight: AppFonts.semiBold);
  TextStyle get title => _base.copyWith(fontSize: AppFontSize.title, fontWeight: AppFonts.semiBold);
  TextStyle get subtitle => _base.copyWith(fontSize: AppFontSize.subtitle, fontWeight: AppFonts.medium);
  TextStyle get sectionLabel => _base.copyWith(
    fontSize: AppFontSize.small,
    fontWeight: AppFonts.semiBold,
    color: _palette.textSecondary,
    letterSpacing: 0.6,
  );

  // Body text
  TextStyle get body => _base.copyWith(fontSize: AppFontSize.body, fontWeight: AppFonts.regular);
  TextStyle get bodyMedium => _base.copyWith(fontSize: AppFontSize.body, fontWeight: AppFonts.medium);
  TextStyle get bodySecondary => _base.copyWith(fontSize: AppFontSize.body, color: _palette.textSecondary);
  TextStyle get caption => _base.copyWith(fontSize: AppFontSize.small, color: _palette.textSecondary);
  TextStyle get tiny => _base.copyWith(fontSize: AppFontSize.caption, fontWeight: AppFonts.semiBold);

  // List items
  TextStyle get listTitle => _base.copyWith(fontSize: AppFontSize.bodyLarge, fontWeight: AppFonts.semiBold);
  TextStyle get listSubtitle => _base.copyWith(fontSize: AppFontSize.small, color: _palette.textSecondary);

  // Buttons
  TextStyle get button => _base.copyWith(fontSize: AppFontSize.body, fontWeight: AppFonts.semiBold);
  TextStyle get buttonSmall => _base.copyWith(fontSize: AppFontSize.small, fontWeight: AppFonts.semiBold);

  // Dialer
  TextStyle get dialNumber =>
      _base.copyWith(fontSize: AppFontSize.dialNumber, fontWeight: AppFonts.medium, letterSpacing: 1.2);
  TextStyle get dialKey => _base.copyWith(fontSize: AppFontSize.dialKey, fontWeight: AppFonts.medium);
  TextStyle get dialKeyLetters => _base.copyWith(
    fontSize: AppFontSize.caption,
    fontWeight: AppFonts.medium,
    color: _palette.textSecondary,
    letterSpacing: 1.5,
  );

  // Call screens (white text on the dark call background, the same in both themes)
  TextStyle get callerName => _base.copyWith(
    fontSize: AppFontSize.callerName,
    fontWeight: AppFonts.semiBold,
    color: AppColors.textOnDark,
    height: 1.2,
  );
  TextStyle get callerDetail => _base.copyWith(fontSize: AppFontSize.subtitle, color: AppColors.textOnDarkSoft);
  TextStyle get callStatus => _base.copyWith(
    fontSize: AppFontSize.body,
    fontWeight: AppFonts.medium,
    color: AppColors.textOnDarkSoft,
    letterSpacing: 0.4,
  );
  TextStyle get callButtonLabel =>
      _base.copyWith(fontSize: AppFontSize.small, color: AppColors.textOnDark, fontWeight: AppFonts.medium);
  TextStyle get callDialKey =>
      _base.copyWith(fontSize: AppFontSize.dialKey, fontWeight: AppFonts.medium, color: AppColors.textOnDark);

  /// Text theme handed to Material widgets so they use the same styles.
  TextTheme get textTheme => TextTheme(
    headlineSmall: headline,
    titleLarge: title,
    titleMedium: subtitle,
    titleSmall: bodyMedium,
    bodyLarge: body.copyWith(fontSize: AppFontSize.bodyLarge),
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: buttonSmall,
    labelSmall: tiny,
  );
}
