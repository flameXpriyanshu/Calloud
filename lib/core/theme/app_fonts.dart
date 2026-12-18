import 'package:flutter/material.dart';

import '../responsive/responsive.dart';

/// The app's single font family and its weights.
class AppFonts {
  AppFonts._();

  /// Poppins is bundled in assets/fonts so it works offline.
  static const String family = 'Poppins';

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
}

/// Every font size in the app (already scaled to the screen).
class AppFontSize {
  AppFontSize._();

  static double get caption => 11.sp;
  static double get small => 12.sp;
  static double get body => 14.sp;
  static double get bodyLarge => 15.sp;
  static double get subtitle => 16.sp;
  static double get title => 18.sp;
  static double get headline => 22.sp;
  static double get display => 30.sp;
  static double get callerName => 32.sp;
  static double get dialNumber => 34.sp;
  static double get dialKey => 28.sp;
}
