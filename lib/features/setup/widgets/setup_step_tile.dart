import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../helpers/setup_steps.dart';

/// One checklist card: what is needed, why, and an Allow button (or a green tick when done).
class SetupStepTile extends StatelessWidget {
  const SetupStepTile({super.key, required this.step});

  final SetupStep step;

  @override
  Widget build(BuildContext context) {
    final tagColor = step.required ? AppColors.reject : context.palette.textSecondary;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(step.icon, color: context.palette.accent, size: AppSpacing.iconMd),
                SizedBox(width: AppSpacing.md),
                Expanded(child: Text(step.title, style: context.text.listTitle)),
                if (step.done)
                  Icon(Icons.check_circle_rounded, color: AppColors.accept, size: AppSpacing.iconMd)
                else
                  Text(
                    step.required ? AppStrings.required : AppStrings.recommended,
                    style: context.text.tiny.copyWith(color: tagColor),
                  ),
              ],
            ),
            SizedBox(height: AppSpacing.sm),
            Text(step.hint, style: context.text.caption),
            if (!step.done && step.extraHint != null) ...[
              SizedBox(height: AppSpacing.xs),
              Text(step.extraHint!, style: context.text.caption.copyWith(color: AppColors.warning)),
            ],
            if (!step.done) ...[
              SizedBox(height: AppSpacing.md),
              // Wrap, so the two buttons stack instead of overflowing with large text.
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (step.onOpenAppInfo != null)
                      OutlinedButton(onPressed: step.onOpenAppInfo, child: const Text(AppStrings.openAppInfo)),
                    FilledButton(onPressed: step.onAction, child: const Text(AppStrings.allow)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
