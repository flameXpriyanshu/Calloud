import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../call/widgets/call_bubbles.dart';
import '../helpers/caller_display.dart';

/// Avatar (with animated bubbles around it), caller name and number shown at the top of call screens.
class CallerHeader extends StatelessWidget {
  const CallerHeader({
    super.key,
    required this.display,
    this.status,
    this.pulse = CallerPulse.still,
    this.pulseColor = AppColors.textOnDark,
  });

  final CallerDisplay display;

  /// Small line above the name, e.g. "Incoming phone call" or a call timer.
  final Widget? status;

  /// How the bubbles around the photo move (ripple while ringing, glow while talking).
  final CallerPulse pulse;
  final Color pulseColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?status,
        SizedBox(height: AppSpacing.sm),
        BubblingAvatar(
          size: AppSpacing.avatarLg,
          pulse: pulse,
          color: pulseColor,
          child: AppAvatar(name: display.avatarName, size: AppSpacing.avatarLg, dark: true),
        ),
        SizedBox(height: AppSpacing.sm),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Text(
            display.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.callerName,
          ),
        ),
        if (display.subtitle != null) ...[
          SizedBox(height: AppSpacing.sm),
          Text(display.subtitle!, style: context.text.callerDetail, textAlign: TextAlign.center),
        ],
      ],
    );
  }
}
