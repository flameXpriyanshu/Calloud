import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../bloc/blocked_numbers_cubit.dart';

/// The "are you sure? → block/unblock → show result" steps, shared by Recents and Settings.
class BlockFlow {
  BlockFlow._();

  /// Asks for confirmation, then blocks the number.
  static Future<void> block(BuildContext context, {required String number, String? name}) async {
    final who = _who(number, name);
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.blockDialogTitle,
      message: AppStrings.blockDialogMessage(who),
      confirmLabel: AppStrings.block,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final result = await context.read<BlockedNumbersCubit>().block(number);
    if (context.mounted) _showResult(context, result, AppStrings.blockedMessage(who));
  }

  /// Asks for confirmation, then unblocks the number.
  static Future<void> unblock(BuildContext context, {required String number, String? name}) async {
    final who = _who(number, name);
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.unblockDialogTitle,
      message: AppStrings.unblockDialogMessage(who),
      confirmLabel: AppStrings.unblock,
    );
    if (!confirmed || !context.mounted) return;
    final result = await context.read<BlockedNumbersCubit>().unblock(number);
    if (context.mounted) _showResult(context, result, AppStrings.unblockedMessage(who));
  }

  static String _who(String number, String? name) =>
      (name != null && name.trim().isNotEmpty) ? name : PhoneNumberUtils.format(number);

  static void _showResult(BuildContext context, BlockActionResult result, String successMessage) {
    switch (result) {
      case BlockActionResult.success:
        AppSnackBar.show(context, successMessage);
      case BlockActionResult.notDefaultApp:
        AppSnackBar.show(context, AppStrings.blockNotDefaultApp, isError: true);
      case BlockActionResult.failed:
        AppSnackBar.show(context, AppStrings.somethingWentWrong, isError: true);
    }
  }
}
