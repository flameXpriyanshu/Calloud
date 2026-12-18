import 'package:flutter/material.dart';

import 'app_text_styles.dart';

/// The colours that change between the light and the dark theme.
///
/// Fixed colours (brand, green call, red reject, the dark call screens) stay in AppColors.
/// Screens read these with `context.palette`, so a theme switch repaints them at once.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.divider,
    required this.segmentTrack,
    required this.segmentThumb,
    required this.softShadow,
    required this.snackBackground,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.switchOn,
    required this.primarySoft,
    required this.acceptSoft,
    required this.rejectSoft,
    required this.whatsAppSoft,
  });

  /// Page background behind the cards.
  final Color background;

  /// Cards, sheets, dialogs and the bottom bar.
  final Color surface;
  final Color divider;

  /// The track behind the Phone / WhatsApp switch, and the raised part that marks the chosen side.
  final Color segmentTrack;
  final Color segmentThumb;
  final Color softShadow;
  final Color snackBackground;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// Theme violet for text, icons and outlines (lighter in dark mode so it stays readable).
  final Color accent;

  /// Track of a switch that is on (a bright violet that the white knob stands out on).
  final Color switchOn;

  /// Soft tints behind purple, green and red buttons and badges.
  final Color primarySoft;
  final Color acceptSoft;
  final Color rejectSoft;
  final Color whatsAppSoft;

  /// The original light look.
  static const AppPalette light = AppPalette(
    background: Color(0xFFF7F5FC),
    surface: Colors.white,
    divider: Color(0xFFE8E4F2),
    segmentTrack: Color(0xFFECE8F5),
    segmentThumb: Colors.white,
    softShadow: Color(0x1A1C1631),
    snackBackground: Color(0xFF1C1631),
    textPrimary: Color(0xFF1C1631),
    textSecondary: Color(0xFF6B6880),
    textMuted: Color(0xFF9F9BB3),
    accent: Color(0xFF6A2BD9),
    switchOn: Color(0xFF6A2BD9),
    primarySoft: Color(0xFFEFE8FD),
    acceptSoft: Color(0xFFE3F6EA),
    rejectSoft: Color(0xFFFDE8E8),
    whatsAppSoft: Color(0xFFE0F5EE),
  );

  /// Dark look ("Nebula night"), taken from the logo: deep navy page, navy cards, bright violet accents.
  static const AppPalette dark = AppPalette(
    background: Color(0xFF0A0C18),
    surface: Color(0xFF151829),
    divider: Color(0xFF262A45),
    segmentTrack: Color(0xFF1C2036),
    segmentThumb: Color(0xFF31366A),
    softShadow: Color(0x66000000),
    snackBackground: Color(0xFF2A2F52),
    textPrimary: Color(0xFFF4F5FC),
    textSecondary: Color(0xFFAEB3D0),
    textMuted: Color(0xFF7A81A3),
    accent: Color(0xFFA08AFF),
    switchOn: Color(0xFF7B4DFF),
    primarySoft: Color(0xFF2B2868),
    acceptSoft: Color(0xFF0E3428),
    rejectSoft: Color(0xFF3B1726),
    whatsAppSoft: Color(0xFF0B3532),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? divider,
    Color? segmentTrack,
    Color? segmentThumb,
    Color? softShadow,
    Color? snackBackground,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? switchOn,
    Color? primarySoft,
    Color? acceptSoft,
    Color? rejectSoft,
    Color? whatsAppSoft,
  }) => AppPalette(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    divider: divider ?? this.divider,
    segmentTrack: segmentTrack ?? this.segmentTrack,
    segmentThumb: segmentThumb ?? this.segmentThumb,
    softShadow: softShadow ?? this.softShadow,
    snackBackground: snackBackground ?? this.snackBackground,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    accent: accent ?? this.accent,
    switchOn: switchOn ?? this.switchOn,
    primarySoft: primarySoft ?? this.primarySoft,
    acceptSoft: acceptSoft ?? this.acceptSoft,
    rejectSoft: rejectSoft ?? this.rejectSoft,
    whatsAppSoft: whatsAppSoft ?? this.whatsAppSoft,
  );

  /// Blends the colours while the theme animates from light to dark.
  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      divider: mix(divider, other.divider),
      segmentTrack: mix(segmentTrack, other.segmentTrack),
      segmentThumb: mix(segmentThumb, other.segmentThumb),
      softShadow: mix(softShadow, other.softShadow),
      snackBackground: mix(snackBackground, other.snackBackground),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      switchOn: mix(switchOn, other.switchOn),
      primarySoft: mix(primarySoft, other.primarySoft),
      acceptSoft: mix(acceptSoft, other.acceptSoft),
      rejectSoft: mix(rejectSoft, other.rejectSoft),
      whatsAppSoft: mix(whatsAppSoft, other.whatsAppSoft),
    );
  }
}

/// Short ways for widgets to reach the current theme's colours and text styles.
extension AppThemeContext on BuildContext {
  /// Colours of the current theme (light or dark).
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  /// Text styles in the current theme's text colours.
  AppTextStyles get text => AppTextStyles(palette);
}
