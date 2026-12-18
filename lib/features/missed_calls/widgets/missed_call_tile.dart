import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/call_source.dart';
import '../../../data/models/missed_call.dart';
import '../helpers/missed_call_grouper.dart';

/// One caller in the missed-call summary, on a single compact row: who called, how many times and when
/// the last call was. The ⓘ button (or a tap on the row) lists every call; the green button calls back
/// and turns into "Called" afterwards.
class MissedCallTile extends StatelessWidget {
  const MissedCallTile({
    super.key,
    required this.group,
    required this.calledBack,
    required this.onCallBack,
    required this.onShowCalls,
  });

  final MissedCallGroup group;
  final bool calledBack;
  final VoidCallback onCallBack;

  /// Opens the list of every missed call from this caller.
  final VoidCallback onShowCalls;

  /// Phone or WhatsApp, for the avatar badge and colours.
  static CallSource sourceOf(MissedCallGroup group) =>
      group.type == MissedCallType.whatsApp ? CallSource.whatsApp : CallSource.phone;

  /// The caller's name, else the number, else "Unknown".
  static String titleOf(MissedCallGroup group) {
    final call = group.latest;
    return call.name ?? (call.number == null ? null : PhoneNumberUtils.format(call.number!)) ?? AppStrings.unknown;
  }

  @override
  Widget build(BuildContext context) {
    final call = group.latest;
    final when = DateTimeUtils.friendlyDate(call.time);
    return InkWell(
      onTap: onShowCalls,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.md, AppSpacing.md),
        child: Row(
          children: [
            SourceAvatar(name: call.name, size: AppSpacing.avatarMd, source: sourceOf(group)),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titleOf(group), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.listTitle),
                  SizedBox(height: AppSpacing.xxs),
                  Row(
                    children: [
                      Icon(Icons.call_missed_rounded, size: AppSpacing.iconSm, color: AppColors.reject),
                      SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          AppStrings.missedCallsTotal(group.count),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.listSubtitle.copyWith(
                            color: AppColors.reject,
                            fontWeight: AppFonts.medium,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppSpacing.xxs),
                  Text(
                    group.count > 1 ? AppStrings.lastMissedAt(when) : when,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.listSubtitle,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: AppStrings.seeAllMissedCalls,
              onPressed: onShowCalls,
              icon: Icon(Icons.info_outline_rounded, color: context.palette.textMuted, size: AppSpacing.iconMd),
            ),
            CallBackButton(calledBack: calledBack, onPressed: onCallBack),
          ],
        ),
      ),
    );
  }
}

/// Round green call button (the same green as every call button in the app); after calling back it becomes
/// a soft "✓ Called" pill that can still be tapped to call again.
class CallBackButton extends StatelessWidget {
  const CallBackButton({super.key, required this.calledBack, required this.onPressed});

  final bool calledBack;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final size = AppSpacing.actionCircle;
    if (calledBack) {
      return Semantics(
        button: true,
        label: AppStrings.calledBack,
        excludeSemantics: true,
        child: Material(
          color: context.palette.acceptSoft,
          borderRadius: BorderRadius.circular(size),
          child: InkWell(
            borderRadius: BorderRadius.circular(size),
            onTap: onPressed,
            child: Container(
              height: size,
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, size: AppSpacing.iconSm, color: AppColors.accept),
                  SizedBox(width: AppSpacing.xs),
                  Text(AppStrings.calledBack, style: context.text.buttonSmall.copyWith(color: AppColors.accept)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Tooltip(
      message: AppStrings.callBack,
      child: Material(
        color: AppColors.accept,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(Icons.call_rounded, color: AppColors.textOnDark, size: AppSpacing.iconMd),
          ),
        ),
      ),
    );
  }
}
