import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../bloc/setup_cubit.dart';
import '../helpers/setup_steps.dart';
import '../widgets/setup_step_tile.dart';

/// Checklist of permissions; shown on first launch and from Settings → App setup.
class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key, this.showContinue = true});

  /// First launch shows a Continue button; from Settings it is just a status page.
  final bool showContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showContinue ? null : AppBar(title: const Text(AppStrings.setupTile)),
      body: SafeArea(
        child: BlocBuilder<SetupCubit, SetupState>(
          builder: (context, state) {
            final steps = SetupSteps.build(state, context.read<SetupCubit>());
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    children: [
                      if (showContinue) ...[
                        SizedBox(height: AppSpacing.lg),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: AppLogo(size: 64.r),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        Text(AppStrings.setupTitle, style: context.text.headline),
                        SizedBox(height: AppSpacing.sm),
                        Text(AppStrings.setupSubtitle, style: context.text.bodySecondary),
                        SizedBox(height: AppSpacing.xl),
                      ],
                      for (final step in steps) ...[SetupStepTile(step: step), SizedBox(height: AppSpacing.md)],
                    ],
                  ),
                ),
                if (showContinue)
                  Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: FilledButton(
                        onPressed: () => _continue(context, state),
                        child: const Text(AppStrings.continueLabel),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _continue(BuildContext context, SetupState state) {
    if (!state.status.requiredGranted) {
      AppSnackBar.show(context, AppStrings.completeRequiredSteps, isError: true);
      return;
    }
    context.read<SetupCubit>().finishSetup();
  }
}
