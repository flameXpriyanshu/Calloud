import 'package:flutter/material.dart';

import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';

/// Big round coloured button with a label underneath (Answer, Reject, End call...).
class RoundCallButton extends StatelessWidget {
  const RoundCallButton({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final size = AppSpacing.callButtonSize;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: Colors.white, size: 32.r),
            ),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        Text(label, style: context.text.callButtonLabel, textAlign: TextAlign.center),
      ],
    );
  }
}
