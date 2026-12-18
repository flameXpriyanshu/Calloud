import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_colors.dart';

/// Shows a short message at the bottom of the screen.
class AppSnackBar {
  AppSnackBar._();

  static void show(BuildContext context, String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.reject : context.palette.snackBackground,
          duration: const Duration(seconds: 3),
        ),
      );
  }
}
