import '../responsive/responsive.dart';

/// Standard gaps, corner radii and icon sizes (already scaled to the screen).
class AppSpacing {
  AppSpacing._();

  static double get xxs => 2.w;
  static double get xs => 4.w;
  static double get sm => 8.w;
  static double get md => 12.w;
  static double get lg => 16.w;
  static double get xl => 24.w;
  static double get xxl => 32.w;

  static double get radiusSm => 8.r;
  static double get radiusMd => 12.r;
  static double get radiusLg => 16.r;
  static double get radiusXl => 24.r;

  static double get iconXs => 13.r;
  static double get iconSm => 16.r;
  static double get iconMd => 22.r;
  static double get iconLg => 28.r;

  static double get avatarXs => 32.r;
  static double get avatarSm => 40.r;
  static double get avatarMd => 46.r;
  static double get avatarDetails => 84.r;
  static double get avatarLg => 104.r;
  static double get actionCircle => 48.r;

  static double get buttonHeight => 40.h;

  /// Widest the SIM label may get on a Recents card before the carrier name is shortened.
  static double get simLabelMaxWidth => 120.w;
  static double get callButtonSize => 72.r;
  static double get callControlSize => 64.r;
}
