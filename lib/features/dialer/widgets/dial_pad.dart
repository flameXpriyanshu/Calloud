import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../helpers/dial_pad_keys.dart';

/// The 3×4 number keypad; used on the Keypad tab (taps) and, dark, during a call (touch and release).
class DialPad extends StatelessWidget {
  const DialPad({super.key, this.onKey, this.onKeyDown, this.onKeyUp, this.dark = false})
    : assert(onKey != null || onKeyDown != null);

  /// Called with the typed character ("0"-"9", "*", "#" or "+") when a key is tapped.
  final ValueChanged<String>? onKey;

  /// During a call: called the moment a key is touched, so its tone starts at once...
  final ValueChanged<String>? onKeyDown;

  /// ...and when the finger lifts, so the tone lasts as long as the key is held.
  final VoidCallback? onKeyUp;

  /// White-on-dark look for the call screen.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final rows = <List<DialPadKey>>[
      for (var i = 0; i < DialPadKeys.all.length; i += 3) DialPadKeys.all.sublist(i, i + 3),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 5.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final key in row)
                  _DialKeyButton(dialKey: key, dark: dark, onKey: onKey, onKeyDown: onKeyDown, onKeyUp: onKeyUp),
              ],
            ),
          ),
      ],
    );
  }
}

/// One round key with its digit and letters.
class _DialKeyButton extends StatelessWidget {
  const _DialKeyButton({required this.dialKey, required this.dark, this.onKey, this.onKeyDown, this.onKeyUp});

  final DialPadKey dialKey;
  final bool dark;
  final ValueChanged<String>? onKey;
  final ValueChanged<String>? onKeyDown;
  final VoidCallback? onKeyUp;

  @override
  Widget build(BuildContext context) {
    final size = 74.r;
    final background = dark ? AppColors.callButton : context.palette.surface;
    final digitStyle = dark ? context.text.callDialKey : context.text.dialKey;
    final letterStyle = dark
        ? context.text.dialKeyLetters.copyWith(color: AppColors.textOnDarkSoft)
        : context.text.dialKeyLetters;
    final pressAndHold = onKeyDown != null;
    final button = Material(
      color: background,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        // In press-and-hold mode the Listener below does the work; the empty tap only shows the ripple.
        onTap: pressAndHold
            ? () {}
            : () {
                HapticFeedback.lightImpact();
                onKey?.call(dialKey.digit);
              },
        onLongPress: pressAndHold || dialKey.longPressValue == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onKey?.call(dialKey.longPressValue!);
              },
        child: SizedBox(
          width: size,
          height: size,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(dialKey.digit, style: digitStyle.copyWith(height: 1.1)),
              if (dialKey.letters.trim().isNotEmpty) Text(dialKey.letters, style: letterStyle),
            ],
          ),
        ),
      ),
    );
    if (!pressAndHold) return button;
    // Raw touches react instantly (no tap delay), so the tone starts on touch and stops on release.
    return Listener(
      onPointerDown: (_) {
        HapticFeedback.lightImpact();
        onKeyDown!(dialKey.digit);
      },
      onPointerUp: (_) => onKeyUp?.call(),
      onPointerCancel: (_) => onKeyUp?.call(),
      child: button,
    );
  }
}
