import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';

/// A track with a green phone knob: drag it from left to right to answer.
class SwipeToAnswer extends StatefulWidget {
  const SwipeToAnswer({super.key, required this.onAnswered, this.label = AppStrings.swipeToAnswer});

  final VoidCallback onAnswered;
  final String label;

  /// Height of the track (fixed, so screens can measure it before laying it out).
  static double get trackHeight => 68.r;

  @override
  State<SwipeToAnswer> createState() => _SwipeToAnswerState();
}

class _SwipeToAnswerState extends State<SwipeToAnswer> with SingleTickerProviderStateMixin {
  // How far the knob has moved: 0 = start, 1 = end. Drawn by ValueListenableBuilder (no setState).
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);
  // Slides the knob back when a swipe is too short; created up front so closing the screen is always safe.
  late final AnimationController _springBack;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _springBack = AnimationController(vsync: this, duration: const Duration(milliseconds: 250))
      ..addListener(() => _progress.value = _springBack.value);
  }

  @override
  void dispose() {
    _springBack.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details, double travel) {
    if (_answered || travel <= 0) return;
    _springBack.stop();
    _progress.value = (_progress.value + details.delta.dx / travel).clamp(0.0, 1.0);
  }

  void _onDragEnd() {
    if (_answered) return;
    if (_progress.value >= AppConstants.swipeAnswerThreshold) {
      _answered = true;
      _progress.value = 1;
      HapticFeedback.mediumImpact();
      widget.onAnswered();
    } else {
      // Not far enough: slide the knob back to the start.
      _springBack.value = _progress.value;
      _springBack.animateTo(0, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = SwipeToAnswer.trackHeight;
    final knob = height - 8.r;
    return LayoutBuilder(
      builder: (context, constraints) {
        final travel = constraints.maxWidth - knob - 8.r;
        return GestureDetector(
          onHorizontalDragUpdate: (d) => _onDragUpdate(d, travel),
          onHorizontalDragEnd: (_) => _onDragEnd(),
          onHorizontalDragCancel: _onDragEnd,
          child: Container(
            height: height,
            padding: EdgeInsets.all(4.r),
            decoration: BoxDecoration(color: AppColors.callButton, borderRadius: BorderRadius.circular(height)),
            child: ValueListenableBuilder<double>(
              valueListenable: _progress,
              builder: (context, progress, _) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Center(
                    child: Opacity(
                      opacity: (1 - progress * 1.6).clamp(0.0, 1.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(widget.label, style: context.text.callButtonLabel),
                          SizedBox(width: 6.w),
                          Icon(Icons.keyboard_double_arrow_right_rounded, color: AppColors.textOnDarkSoft, size: 20.r),
                        ],
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(progress * travel, 0),
                    child: Container(
                      key: const ValueKey('swipe-answer-knob'),
                      width: knob,
                      height: knob,
                      decoration: const BoxDecoration(color: AppColors.accept, shape: BoxShape.circle),
                      child: Icon(Icons.call_rounded, color: Colors.white, size: 28.r),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
