import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../responsive/responsive.dart';
import '../theme/app_colors.dart';

/// The Calloud logo: a white phone handset with three voice bars ("call aloud") on a purple circle.
///
/// It is drawn here from simple shapes (an arc, rounded lines and a gradient), not taken from any icon
/// set or other artwork, so the app owns it outright. The Android launcher icon, splash screen and
/// notification icon draw the very same shapes on the same 108-unit grid
/// (android/app/src/main/res/drawable/ic_launcher_*.xml, splash_logo.xml, ic_stat_call.xml).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size});

  /// Width and height of the logo (defaults to a medium size for this screen).
  final double? size;

  @override
  Widget build(BuildContext context) {
    final side = size ?? 72.r;
    return Semantics(
      label: 'Calloud logo',
      image: true,
      child: SizedBox.square(
        dimension: side,
        child: const CustomPaint(painter: CalloudLogoPainter()),
      ),
    );
  }
}

/// Paints the logo exactly as Android shows the launcher icon: the 108-unit icon grid seen through a
/// round mask of 72 units (the part of an adaptive icon a launcher shows).
class CalloudLogoPainter extends CustomPainter {
  const CalloudLogoPainter();

  /// Size of the Android adaptive-icon grid, and the round part of it a launcher shows.
  static const double grid = 108;
  static const double visible = 72;
  static const Offset center = Offset(54, 54);

  /// How big the white mark is inside the icon (the same value as in the Android XML files).
  static const double markScale = 0.72;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // Fit the visible 72-unit circle of the grid to the widget.
    canvas.scale(size.shortestSide / visible);
    canvas.translate(-(grid - visible) / 2, -(grid - visible) / 2);
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: visible / 2)));

    final everything = Offset.zero & const Size(grid, grid);
    canvas.drawRect(everything, Paint()..shader = AppColors.logoGradient.createShader(everything));

    canvas.translate(center.dx, center.dy);
    canvas.scale(markScale);
    canvas.translate(-center.dx, -center.dy);
    paintMark(canvas, Colors.white);
    canvas.restore();
  }

  /// The white mark on the 108-unit grid, centred on (54, 54) before scaling.
  static void paintMark(Canvas canvas, Color color) {
    Paint stroke(double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;

    // Handset: a quarter circle (the handle) bending round the bottom left...
    final handle = Rect.fromCircle(center: const Offset(54.5, 50), radius: 22);
    canvas.drawArc(handle, math.pi / 2, math.pi / 2, false, stroke(8.5));
    // ...with a wider ear piece at the top and mouth piece at the bottom, both facing inwards.
    canvas.drawLine(const Offset(32.5, 50), const Offset(39.5, 50), stroke(12.5));
    canvas.drawLine(const Offset(54.5, 72), const Offset(54.5, 65), stroke(12.5));

    // Three voice bars: the caller's name being spoken aloud.
    final bar = stroke(6.5);
    canvas.drawLine(const Offset(61.5, 39), const Offset(61.5, 49), bar);
    canvas.drawLine(const Offset(70, 33), const Offset(70, 55), bar);
    canvas.drawLine(const Offset(78.5, 37), const Offset(78.5, 51), bar);
  }

  @override
  bool shouldRepaint(CalloudLogoPainter oldDelegate) => false;
}
