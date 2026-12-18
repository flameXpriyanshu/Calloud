import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/phone_number_utils.dart';

/// Asks for a phone number to block; returns null if cancelled.
Future<String?> showAddBlockedNumberDialog(BuildContext context) {
  return showDialog<String>(context: context, builder: (_) => const _AddBlockedNumberDialog());
}

class _AddBlockedNumberDialog extends StatefulWidget {
  const _AddBlockedNumberDialog();

  @override
  State<_AddBlockedNumberDialog> createState() => _AddBlockedNumberDialogState();
}

// Stateful only to own the text controller (no setState is used).
class _AddBlockedNumberDialogState extends State<_AddBlockedNumberDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final number = PhoneNumberUtils.dialable(_controller.text);
    if (number.isNotEmpty) Navigator.of(context).pop(number);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.blockANumber),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(hintText: AppStrings.phoneNumberLabel),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(AppStrings.cancel)),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => FilledButton(
            onPressed: PhoneNumberUtils.dialable(value.text).isEmpty ? null : _submit,
            child: const Text(AppStrings.block),
          ),
        ),
      ],
    );
  }
}
