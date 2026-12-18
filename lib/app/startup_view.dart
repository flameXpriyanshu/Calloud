import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/responsive/responsive.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/app_loader.dart';
import '../core/widgets/app_logo.dart';

/// The first Flutter screen, shown only while the app checks its permissions at start-up.
///
/// It continues Android's splash screen: the same round logo, the same size, exactly in the middle of the
/// same page colour, so nothing jumps when the splash hands over. The name and a loader then appear under
/// it. Nothing here waits on purpose: it is replaced as soon as the check is done.
class StartupView extends StatelessWidget {
  const StartupView({super.key});

  /// Size of the logo on Android's splash screen (the round logo in splash_logo.xml).
  static double get logoSize => 128.r;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Equal space above and below the logo keeps it exactly centred, like the splash screen.
          const Spacer(),
          AppLogo(size: logoSize),
          Expanded(
            child: Column(
              children: [
                SizedBox(height: AppSpacing.xl),
                Text(AppStrings.appName, style: context.text.headline),
                SizedBox(height: AppSpacing.xxs),
                Text(AppStrings.tagline, style: context.text.bodySecondary),
                SizedBox(height: AppSpacing.xl),
                AppLoader(size: 26.r),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
