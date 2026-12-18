import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/missed_calls_cubit.dart';

/// Red card on Recents while missed calls are still waiting (the summary was closed without OK); opens the summary.
class MissedCallsWaitingCard extends StatelessWidget {
  const MissedCallsWaitingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final waiting = context.select<MissedCallsCubit, int>((c) => c.state.waitingCount);
    if (waiting == 0) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
      child: Material(
        color: context.palette.rejectSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          onTap: () => context.read<MissedCallsCubit>().open(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Icon(Icons.phone_missed_rounded, color: AppColors.reject, size: AppSpacing.iconMd),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    AppStrings.missedCallsWaiting(waiting),
                    style: context.text.bodyMedium.copyWith(color: AppColors.reject),
                  ),
                ),
                Text(AppStrings.view, style: context.text.button.copyWith(color: AppColors.reject)),
                Icon(Icons.chevron_right_rounded, color: AppColors.reject, size: AppSpacing.iconMd),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
