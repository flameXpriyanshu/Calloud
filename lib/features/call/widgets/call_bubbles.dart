import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// How the bubbles around the caller's photo move.
enum CallerPulse {
  /// Rings ripple outwards one after another: the call is ringing or being dialled.
  ripple,

  /// A slow breathing glow with small bubbles circling the photo: the call is connected.
  glow,

  /// A faint halo that does not move: the call is on hold or has ended.
  still,
}

/// True when the user turned on Android's "Remove animations" setting; the bubbles then stay still.
bool _reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The caller's photo with animated bubbles around it on the call screens.
class BubblingAvatar extends StatefulWidget {
  const BubblingAvatar({
    super.key,
    required this.size,
    required this.pulse,
    required this.child,
    this.color = AppColors.textOnDark,
  });

  /// Diameter of the photo; the bubbles use a little more room around it.
  final double size;
  final CallerPulse pulse;
  final Color color;
  final Widget child;

  /// How much wider than the photo the bubble area is.
  static const double spread = 1.55;

  @override
  State<BubblingAvatar> createState() => _BubblingAvatarState();
}

// Note: no setState here; the painter listens to the controller directly.
class _BubblingAvatarState extends State<BubblingAvatar> with SingleTickerProviderStateMixin {
  // One long loop; ripples and breaths repeat a whole number of times inside it, so it never jumps.
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant BubblingAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  // Moves only while the call is ringing or connected and the user allows animations.
  void _sync() {
    final animate = widget.pulse != CallerPulse.still && !_reduceMotion(context);
    if (animate && !_controller.isAnimating) _controller.repeat();
    if (!animate && _controller.isAnimating) _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size * BubblingAvatar.spread,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AvatarBubblesPainter(
            progress: _controller,
            pulse: widget.pulse,
            color: widget.color,
            photoRadius: widget.size / 2,
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}

class _AvatarBubblesPainter extends CustomPainter {
  _AvatarBubblesPainter({required this.progress, required this.pulse, required this.color, required this.photoRadius})
    : super(repaint: progress);

  final Animation<double> progress;
  final CallerPulse pulse;
  final Color color;
  final double photoRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final room = size.shortestSide / 2 - photoRadius;
    final t = progress.value;
    switch (pulse) {
      case CallerPulse.ripple:
        _ripples(canvas, center, room, t);
      case CallerPulse.glow:
        _glow(canvas, center, room, t);
      case CallerPulse.still:
        canvas.drawCircle(center, photoRadius + room * 0.35, Paint()..color = color.withValues(alpha: 0.07));
    }
  }

  // Three rings grow out of the photo and fade, one after another (five waves per loop).
  void _ripples(Canvas canvas, Offset center, double room, double t) {
    for (var i = 0; i < 3; i++) {
      final phase = (t * 5 + i / 3) % 1.0;
      final radius = photoRadius + room * Curves.easeOut.transform(phase);
      final fade = 1 - phase;
      canvas.drawCircle(center, radius, Paint()..color = color.withValues(alpha: 0.10 * fade));
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withValues(alpha: 0.35 * fade),
      );
    }
  }

  // A halo that breathes slowly, with four small bubbles circling the photo.
  void _glow(Canvas canvas, Offset center, double room, double t) {
    final breath = (math.sin(t * 2 * math.pi * 4) + 1) / 2;
    canvas.drawCircle(
      center,
      photoRadius + room * (0.3 + 0.2 * breath),
      Paint()..color = color.withValues(alpha: 0.08 + 0.05 * breath),
    );
    final orbit = photoRadius + room * 0.72;
    for (var i = 0; i < 4; i++) {
      final angle = 2 * math.pi * (t + i / 4);
      final bob = (math.sin(2 * math.pi * (t * 3 + i / 4)) + 1) / 2;
      final bubble = center + Offset(math.cos(angle), math.sin(angle)) * orbit;
      final radius = room * (0.07 + 0.05 * bob);
      canvas.drawCircle(bubble, radius, Paint()..color = color.withValues(alpha: 0.18 + 0.12 * bob));
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarBubblesPainter old) =>
      old.pulse != pulse || old.color != color || old.photoRadius != photoRadius || old.progress != progress;
}

/// Call screen background: the dark gradient with soft see-through bubbles drifting slowly upwards.
class CallBackdrop extends StatefulWidget {
  const CallBackdrop({super.key, required this.colors, required this.child});

  /// Top and bottom colours of the gradient.
  final List<Color> colors;
  final Widget child;

  @override
  State<CallBackdrop> createState() => _CallBackdropState();
}

// Note: no setState here; the painter listens to the controller directly.
class _CallBackdropState extends State<CallBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 40));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: widget.colors),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _FloatingBubblesPainter(progress: _controller)),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// One background bubble: where it starts across the screen, its size, how many trips it makes per loop,
/// where in its trip it starts and how far it sways sideways.
class _Bubble {
  const _Bubble(this.x, this.size, this.trips, this.offset, this.sway);

  final double x;
  final double size;
  final int trips;
  final double offset;
  final double sway;
}

class _FloatingBubblesPainter extends CustomPainter {
  _FloatingBubblesPainter({required this.progress}) : super(repaint: progress);

  final Animation<double> progress;

  // Fixed positions so every call looks the same and nothing is random.
  static const List<_Bubble> _bubbles = [
    _Bubble(0.08, 0.050, 2, 0.00, 0.03),
    _Bubble(0.22, 0.028, 3, 0.35, 0.02),
    _Bubble(0.35, 0.070, 1, 0.62, 0.04),
    _Bubble(0.50, 0.022, 3, 0.15, 0.02),
    _Bubble(0.63, 0.045, 2, 0.80, 0.03),
    _Bubble(0.78, 0.060, 1, 0.25, 0.04),
    _Bubble(0.90, 0.030, 2, 0.55, 0.02),
    _Bubble(0.15, 0.036, 1, 0.90, 0.03),
    _Bubble(0.70, 0.026, 3, 0.70, 0.02),
    _Bubble(0.44, 0.040, 2, 0.45, 0.03),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final fill = Paint()..color = AppColors.textOnDark.withValues(alpha: 0.05);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.textOnDark.withValues(alpha: 0.10);
    for (final bubble in _bubbles) {
      final trip = (t * bubble.trips + bubble.offset) % 1.0;
      final radius = bubble.size * size.width;
      final x = (bubble.x + bubble.sway * math.sin(2 * math.pi * trip * 2)) * size.width;
      final y = size.height + radius - trip * (size.height + radius * 2);
      canvas.drawCircle(Offset(x, y), radius, fill);
      canvas.drawCircle(Offset(x, y), radius, edge);
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingBubblesPainter old) => old.progress != progress;
}
