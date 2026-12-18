import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../call/bloc/call_cubit.dart';
import '../../call/bloc/call_state.dart';

/// Lets the user pick (or write) a text to send while declining a ringing phone call; null if cancelled.
/// Closes by itself if the call stops ringing meanwhile.
Future<String?> showQuickReplySheet(BuildContext context, {required String callId}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => _CloseWhenCallStops(callId: callId, child: const _QuickReplyList()),
  );
  if (choice != _writeOwn || !context.mounted) return choice;
  return showDialog<String>(
    context: context,
    builder: (_) => _CloseWhenCallStops(callId: callId, child: const _OwnMessageDialog()),
  );
}

// Returned by the list when the user wants to type their own text.
const String _writeOwn = '\u0000write-own';

/// Closes the sheet or dialog as soon as this call is no longer ringing (answered elsewhere, caller hung up...).
class _CloseWhenCallStops extends StatelessWidget {
  const _CloseWhenCallStops({required this.callId, required this.child});

  final String callId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<CallCubit, CallState>(
      listenWhen: (previous, current) => previous.ringingCall?.id == callId && current.ringingCall?.id != callId,
      listener: (context, _) => Navigator.of(context).pop(),
      child: child,
    );
  }
}

/// The ready-made replies plus "Write your own…".
class _QuickReplyList extends StatelessWidget {
  const _QuickReplyList();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(AppStrings.quickReplyTitle, style: context.text.title),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, AppSpacing.sm),
            child: Text(AppStrings.quickReplyHint, style: context.text.bodySecondary),
          ),
          for (final reply in AppStrings.quickReplies)
            ListTile(
              leading: Icon(Icons.sms_outlined, color: context.palette.accent),
              title: Text(reply, style: context.text.body),
              onTap: () => Navigator.of(context).pop(reply),
            ),
          ListTile(
            leading: Icon(Icons.edit_outlined, color: context.palette.accent),
            title: Text(AppStrings.writeOwnMessage, style: context.text.body),
            onTap: () => Navigator.of(context).pop(_writeOwn),
          ),
          SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _OwnMessageDialog extends StatefulWidget {
  const _OwnMessageDialog();

  @override
  State<_OwnMessageDialog> createState() => _OwnMessageDialogState();
}

// Stateful only to own the text controller (no setState is used).
class _OwnMessageDialogState extends State<_OwnMessageDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.quickReplyTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: AppStrings.messageHint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(AppStrings.cancel)),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) =>
              FilledButton(onPressed: value.text.trim().isEmpty ? null : _send, child: const Text(AppStrings.send)),
        ),
      ],
    );
  }
}
