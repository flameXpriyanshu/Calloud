import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/call_models.dart';

/// Dual SIM: buttons to choose which SIM places the outgoing call.
class SimPicker extends StatelessWidget {
  const SimPicker({super.key, required this.accounts, required this.onSelected});

  final List<PhoneAccountOption> accounts;
  final ValueChanged<PhoneAccountOption> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(AppStrings.chooseSim, style: context.text.callerDetail),
        SizedBox(height: AppSpacing.md),
        for (final account in accounts)
          Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.callButton,
                  foregroundColor: AppColors.textOnDark,
                ),
                onPressed: () => onSelected(account),
                icon: const Icon(Icons.sim_card_rounded),
                label: Text(account.label),
              ),
            ),
          ),
      ],
    );
  }
}
