import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../data/repositories/call_repository.dart';
import '../../../data/repositories/phone_data_repositories.dart';
import '../../../data/repositories/system_repositories.dart';
import '../../call/bloc/call_cubit.dart';

/// Call, Message, WhatsApp, Copy and Contact for any number, with a short message when something fails.
class NumberActions {
  NumberActions._();

  /// Places a phone call to the number.
  static Future<void> call(BuildContext context, String number) async {
    final result = await context.read<CallCubit>().placeCall(number);
    if (!context.mounted || result == PlaceCallResult.success) return;
    AppSnackBar.show(
      context,
      result == PlaceCallResult.permissionDenied ? AppStrings.permissionMissing : AppStrings.somethingWentWrong,
      isError: true,
    );
  }

  /// Opens the messages app with a new text to the number.
  static Future<void> message(BuildContext context, String number) async {
    final opened = await context.read<PhoneActionsRepository>().sendMessage(number);
    if (!opened && context.mounted) AppSnackBar.show(context, AppStrings.noMessagesApp, isError: true);
  }

  /// Opens the WhatsApp chat with the number, where the user can message or call.
  static Future<void> whatsApp(BuildContext context, String number, {String? name}) async {
    final result = await context.read<PhoneActionsRepository>().openWhatsAppChat(number, name: name);
    if (!context.mounted) return;
    switch (result) {
      case WhatsAppOpenResult.appOpened:
        AppSnackBar.show(context, AppStrings.whatsAppOpenedWithoutChat);
      case WhatsAppOpenResult.notInstalled:
        AppSnackBar.show(context, AppStrings.whatsAppNotInstalled, isError: true);
      case WhatsAppOpenResult.failed:
        AppSnackBar.show(context, AppStrings.somethingWentWrong, isError: true);
      case WhatsAppOpenResult.chatOpened:
        break;
    }
  }

  /// Copies the number so it can be pasted anywhere.
  static Future<void> copy(BuildContext context, String number) async {
    await context.read<PhoneActionsRepository>().copy(number);
    if (context.mounted) AppSnackBar.show(context, AppStrings.numberCopied);
  }

  /// Shows the saved contact, or lets the user save the number as a new or existing contact.
  static Future<void> openContact(BuildContext context, String number) async {
    final opened = await context.read<PhoneActionsRepository>().openContactCard(number);
    if (!opened && context.mounted) AppSnackBar.show(context, AppStrings.contactsAppMissing, isError: true);
  }
}
