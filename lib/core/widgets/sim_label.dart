import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Which SIM a call used: a small SIM icon with "SIM 1 · Jio" (the same on Recents and call details).
class SimLabel extends StatelessWidget {
  const SimLabel({super.key, required this.slot, this.carrier});

  final int slot;
  final String? carrier;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.sim_card_outlined, size: AppSpacing.iconXs, color: context.palette.textSecondary),
        SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            AppStrings.simLabel(slot, carrier),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.caption,
          ),
        ),
      ],
    );
  }
}
