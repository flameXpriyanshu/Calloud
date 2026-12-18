import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/call_source.dart';
import '../../../data/models/missed_call.dart';
import '../helpers/missed_call_grouper.dart';
import 'missed_call_tile.dart';

/// Bottom sheet behind a missed-call row's ⓘ button: the caller, whether it was a phone or WhatsApp call,
/// the time of every missed call (it scrolls, so 30 calls are fine) and a Call Back button.
Future<void> showMissedCallTimesSheet(
  BuildContext context, {
  required MissedCallGroup group,
  required bool calledBack,
  required VoidCallback onCallBack,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _MissedCallTimesSheet(
      group: group,
      calledBack: calledBack,
      onCallBack: () {
        // Close the sheet first so the call screen (or WhatsApp) opens on a clean summary.
        Navigator.of(sheetContext).pop();
        onCallBack();
      },
    ),
  );
}

class _MissedCallTimesSheet extends StatelessWidget {
  const _MissedCallTimesSheet({required this.group, required this.calledBack, required this.onCallBack});

  final MissedCallGroup group;
  final bool calledBack;
  final VoidCallback onCallBack;

  @override
  Widget build(BuildContext context) {
    final call = group.latest;
    final source = MissedCallTile.sourceOf(group);
    final number = call.number == null ? null : PhoneNumberUtils.format(call.number!);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  SourceAvatar(name: call.name, size: AppSpacing.avatarMd * 1.2, source: source),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          MissedCallTile.titleOf(group),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.title,
                        ),
                        if (call.name != null && number != null) Text(number, style: context.text.listSubtitle),
                        SizedBox(height: AppSpacing.xs),
                        SourceTag(source: source),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.sm),
              child: Text(AppStrings.missedCallsTotal(group.count).toUpperCase(), style: context.text.sectionLabel),
            ),
            Flexible(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  itemCount: group.calls.length,
                  separatorBuilder: (_, _) => Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                  itemBuilder: (_, index) => _MissedTimeRow(call: group.calls[index]),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accept,
                  foregroundColor: Colors.white,
                  minimumSize: Size.fromHeight(AppSpacing.buttonHeight + AppSpacing.sm),
                ),
                onPressed: onCallBack,
                icon: Icon(calledBack ? Icons.check_rounded : Icons.call_rounded, size: AppSpacing.iconSm),
                label: Text(calledBack ? AppStrings.calledBack : AppStrings.callBack),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "↙ Today, 10:42 AM" for one missed call.
class _MissedTimeRow extends StatelessWidget {
  const _MissedTimeRow({required this.call});

  final MissedCall call;

  @override
  Widget build(BuildContext context) {
    final circle = AppSpacing.avatarXs;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: circle,
            height: circle,
            decoration: BoxDecoration(color: context.palette.rejectSoft, shape: BoxShape.circle),
            child: Icon(Icons.call_missed_rounded, size: AppSpacing.iconSm, color: AppColors.reject),
          ),
          SizedBox(width: AppSpacing.md),
          Expanded(child: Text(DateTimeUtils.friendlyDate(call.time), style: context.text.bodyMedium)),
        ],
      ),
    );
  }
}
