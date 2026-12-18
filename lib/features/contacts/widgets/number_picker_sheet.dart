import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/contact.dart';

/// Bottom sheet that lets the user pick which of a contact's numbers to call.
Future<String?> showNumberPickerSheet(BuildContext context, Contact contact) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: Text(AppStrings.chooseNumber, style: context.text.title),
          ),
          for (final phone in contact.phones)
            ListTile(
              leading: const Icon(Icons.call_rounded),
              title: Text(PhoneNumberUtils.format(phone.number)),
              subtitle: Text(phone.label),
              onTap: () => Navigator.of(sheetContext).pop(phone.number),
            ),
          SizedBox(height: AppSpacing.sm),
        ],
      ),
    ),
  );
}
