import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/call_source.dart';
import '../../../data/models/call_log_entry.dart';
import '../../../data/models/whatsapp_call_entry.dart';
import '../helpers/call_log_formatter.dart';

/// One WhatsApp call card, laid out and worded like a phone call card ("Incoming", "Missed"...);
/// "Call Back" opens the chat in WhatsApp, where the call button is.
class WhatsAppCallLogTile extends StatelessWidget {
  const WhatsAppCallLogTile({super.key, required this.entry, required this.onCallBack});

  final WhatsAppCallEntry entry;
  final VoidCallback onCallBack;

  @override
  Widget build(BuildContext context) {
    final number = entry.number == null ? null : PhoneNumberUtils.format(entry.number!);
    final title = entry.name ?? number ?? AppStrings.unknown;
    final type = entry.type;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SourceAvatar(name: entry.name, size: AppSpacing.avatarMd, source: CallSource.whatsApp),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.listTitle.copyWith(
                                color: type == CallLogType.missed ? AppColors.reject : null,
                              ),
                            ),
                          ),
                          SizedBox(width: AppSpacing.sm),
                          Text(DateTimeUtils.time(entry.time), style: context.text.caption),
                        ],
                      ),
                      if (entry.name != null && number != null) ...[
                        SizedBox(height: AppSpacing.xxs),
                        Text(number, style: context.text.listSubtitle),
                      ],
                      SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            CallLogFormatter.icon(type),
                            size: AppSpacing.iconSm,
                            color: CallLogFormatter.color(context, type),
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              CallLogFormatter.label(type),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.listSubtitle,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            // The same green call button as phone calls; the avatar badge shows it is WhatsApp.
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accept,
                foregroundColor: Colors.white,
                textStyle: context.text.buttonSmall,
              ),
              onPressed: onCallBack,
              icon: Icon(Icons.call_rounded, size: AppSpacing.iconSm),
              label: const Text(AppStrings.callBack),
            ),
          ],
        ),
      ),
    );
  }
}
