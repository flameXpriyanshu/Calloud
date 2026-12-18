import 'package:flutter/material.dart';

import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../helpers/call_controls.dart';

/// Round in-call button (Mute, Speaker, Hold...) that turns white when switched on.
class CallControlButton extends StatelessWidget {
  const CallControlButton({super.key, required this.control});

  final CallControl control;

  @override
  Widget build(BuildContext context) {
    final size = AppSpacing.callControlSize;
    final background = control.active ? AppColors.callButtonActive : AppColors.callButton;
    final iconColor = control.active ? AppColors.callButtonIconActive : AppColors.textOnDark;
    return Opacity(
      opacity: control.enabled ? 1 : 0.4,
      child: SizedBox(
        width: 96.w,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: background,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: control.enabled ? control.onTap : null,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Icon(control.icon, color: iconColor, size: AppSpacing.iconLg),
                ),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Text(control.label, style: context.text.callButtonLabel, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
