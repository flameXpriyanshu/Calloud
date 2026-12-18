import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../responsive/responsive.dart';
import '../theme/app_palette.dart';

/// The app's one loading indicator: a small round purple spinner, the same on every screen.
class AppLoader extends StatelessWidget {
  const AppLoader({super.key, this.size});

  /// Width and height of the spinner.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final side = size ?? 28.r;
    return Center(
      child: SizedBox.square(
        dimension: side,
        child: CircularProgressIndicator(
          strokeWidth: side / 9,
          strokeCap: StrokeCap.round,
          color: context.palette.accent,
          backgroundColor: context.palette.primarySoft,
          semanticsLabel: AppStrings.loading,
        ),
      ),
    );
  }
}
