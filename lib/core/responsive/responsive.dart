import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Scales every size to the phone's screen so the layout looks the same on small and large phones.
class Responsive {
  Responsive._();

  /// Screen size the designs were made for (a typical 6.1" phone).
  static const Size designSize = Size(390, 844);

  static double _widthScale = 1;
  static double _heightScale = 1;
  static double _textScale = 1;

  /// Reads the real screen size; called once at the top of the app.
  static void init(Size screenSize) {
    if (screenSize.isEmpty) return;
    _widthScale = screenSize.width / designSize.width;
    _heightScale = screenSize.height / designSize.height;
    _textScale = math.min(_widthScale, _heightScale).clamp(0.8, 1.35);
  }

  /// Width-based size (paddings, widths).
  static double width(num value) => value * _widthScale;

  /// Height-based size (vertical gaps, heights).
  static double height(num value) => value * _heightScale;

  /// Size that keeps its shape (icons, circles, corner radius).
  static double radius(num value) => value * math.min(_widthScale, _heightScale);

  /// Font size scaled to the screen.
  static double font(num value) => value * _textScale;
}

/// Short helpers so sizes read like `16.w`, `24.h`, `12.r` and `14.sp`.
extension ResponsiveNum on num {
  double get w => Responsive.width(this);
  double get h => Responsive.height(this);
  double get r => Responsive.radius(this);
  double get sp => Responsive.font(this);
}
