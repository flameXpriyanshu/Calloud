import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/sim_label.dart';
import '../../../data/models/call_log_entry.dart';
import '../helpers/call_log_formatter.dart';

/// One call history card: who, the time (top right), the call type and talk time, then one row of
/// equal-height actions: Call Back, Block / Unblock and ⓘ details. Tapping the card also opens the details.
class CallLogTile extends StatelessWidget {
  const CallLogTile({
    super.key,
    required this.entry,
    required this.isBlocked,
    required this.onCallBack,
    required this.onBlockToggle,
    this.onOpenDetails,
  });

  final CallLogEntry entry;
  final bool isBlocked;
  final VoidCallback onCallBack;
  final VoidCallback onBlockToggle;

  /// Opens every call with this number and more actions; null for hidden numbers.
  final VoidCallback? onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final hasNumber = entry.canCallBack;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetails,
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppAvatar(name: entry.name, size: AppSpacing.avatarMd),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _CallInfo(entry: entry, isBlocked: isBlocked),
                  ),
                ],
              ),
              SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accept,
                        foregroundColor: Colors.white,
                        textStyle: context.text.buttonSmall,
                      ),
                      onPressed: hasNumber ? onCallBack : null,
                      icon: Icon(Icons.call_rounded, size: AppSpacing.iconSm),
                      label: const Text(AppStrings.callBack),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isBlocked ? context.palette.accent : AppColors.reject,
                        side: BorderSide(color: isBlocked ? context.palette.accent : AppColors.reject),
                      ),
                      onPressed: hasNumber ? onBlockToggle : null,
                      icon: Icon(isBlocked ? Icons.lock_open_rounded : Icons.block_rounded, size: AppSpacing.iconSm),
                      label: Text(isBlocked ? AppStrings.unblock : AppStrings.block),
                    ),
                  ),
                  if (onOpenDetails != null) ...[
                    SizedBox(width: AppSpacing.sm),
                    DetailsSquareButton(onPressed: onOpenDetails!),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Name (red when missed) with the time on the right, the number under a saved name, then the call type
/// with the SIM used on the right, under the time.
class _CallInfo extends StatelessWidget {
  const _CallInfo({required this.entry, required this.isBlocked});

  final CallLogEntry entry;
  final bool isBlocked;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      CallLogFormatter.title(entry),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.listTitle.copyWith(
                        color: entry.type == CallLogType.missed ? AppColors.reject : null,
                      ),
                    ),
                  ),
                  if (isBlocked) ...[SizedBox(width: AppSpacing.sm), const _BlockedBadge()],
                ],
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Text(CallLogFormatter.time(entry), style: context.text.caption),
          ],
        ),
        if (entry.name != null && entry.canCallBack) ...[
          SizedBox(height: AppSpacing.xxs),
          Text(PhoneNumberUtils.format(entry.number), style: context.text.listSubtitle),
        ],
        SizedBox(height: AppSpacing.xxs),
        Row(
          children: [
            Icon(
              CallLogFormatter.icon(entry.type),
              size: AppSpacing.iconSm,
              color: CallLogFormatter.color(context, entry.type),
            ),
            SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                CallLogFormatter.subtitle(entry),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.listSubtitle,
              ),
            ),
            if (entry.simSlot != null) ...[
              SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: AppSpacing.simLabelMaxWidth),
                child: SimLabel(slot: entry.simSlot!, carrier: entry.simName),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Square ⓘ button, as tall as the Call Back and Block buttons beside it.
class DetailsSquareButton extends StatelessWidget {
  const DetailsSquareButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final side = AppSpacing.buttonHeight;
    return Tooltip(
      message: AppStrings.callDetails,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          fixedSize: Size.square(side),
          minimumSize: Size.square(side),
          padding: EdgeInsets.zero,
          foregroundColor: context.palette.accent,
          side: BorderSide(color: context.palette.divider),
        ),
        onPressed: onPressed,
        child: Icon(Icons.info_outline_rounded, size: AppSpacing.iconMd),
      ),
    );
  }
}

/// Small red "Blocked" label next to the caller's name.
class _BlockedBadge extends StatelessWidget {
  const _BlockedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        color: context.palette.rejectSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(AppStrings.blockedBadge, style: context.text.tiny.copyWith(color: AppColors.reject)),
    );
  }
}
