import 'package:flutter/material.dart';

/// The colours that look the same in the light and the dark theme.
///
/// Colours that change with the theme (page background, cards, text, soft tints) are in
/// AppPalette (app_palette.dart); widgets read those with `context.palette`.
class AppColors {
  AppColors._();

  // Brand
  static const Color brandPurple = Color(0xFF6A2BD9);

  /// Seed of the Material colour scheme. In widgets use `context.palette.accent` instead.
  static const Color primary = brandPurple;

  /// The three colours of the logo's "Nebula" sweep (must match GRADIENT in tool/make_brand_icons.py).
  static const Color logoMagenta = Color(0xFFD84DF2);
  static const Color logoViolet = Color(0xFF7B4DFF);
  static const Color logoBlue = Color(0xFF2F6BFF);

  /// The logo background: magenta at the top left, violet in the middle, blue at the bottom right.
  static const LinearGradient logoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [logoMagenta, logoViolet, logoBlue],
  );

  // Call actions
  static const Color accept = Color(0xFF1FAF5A);
  static const Color reject = Color(0xFFE5484D);
  static const Color whatsApp = Color(0xFF25D366);
  static const Color whatsAppDark = Color(0xFF128C7E);
  static const Color warning = Color(0xFFF59E0B);

  // Text on the dark call screens
  static const Color textOnDark = Colors.white;
  static const Color textOnDarkSoft = Color(0xB3FFFFFF);

  // Call screens (dark versions of the logo colours: deep purple to deep blue)
  static const Color callBackgroundTop = Color(0xFF2B0B57);
  static const Color callBackgroundBottom = Color(0xFF0E2A66);
  static const Color whatsAppBackgroundTop = Color(0xFF073B32);
  static const Color whatsAppBackgroundBottom = Color(0xFF0B5E4F);
  static const Color callButton = Color(0x26FFFFFF);
  static const Color callButtonActive = Colors.white;
  static const Color callButtonIconActive = callBackgroundTop;

  /// Soft colours for caller avatars (picked by name so the same person keeps the same colour).
  static const List<Color> avatarPalette = [
    Color(0xFF7B4FE0),
    Color(0xFFE0468F),
    Color(0xFF3D8FE0),
    Color(0xFF34B27B),
    Color(0xFFF08A4B),
    Color(0xFF3BB2C4),
    Color(0xFFB04FC8),
  ];
}
