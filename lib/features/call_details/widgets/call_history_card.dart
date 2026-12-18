import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/sim_label.dart';
import '../../../data/models/call_log_entry.dart';
import '../../call_logs/helpers/call_log_formatter.dart';
import '../helpers/number_history.dart';

/// Every recent call with one person: a "5 calls · 12m talk time" line, then one row per call.
class CallHistoryCard extends StatelessWidget {
  const CallHistoryCard({super.key, required this.calls});

  final List<CallLogEntry> calls;

  @override
  Widget build(BuildContext context) {
    final talkTime = DateTimeUtils.shortDuration(NumberHistory.talkTime(calls));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xl, AppSpacing.xs, AppSpacing.sm),
          child: Row(
            children: [
              Expanded(child: Text(AppStrings.callHistoryHeading.toUpperCase(), style: context.text.sectionLabel)),
              if (calls.isNotEmpty) Text(AppStrings.callsSummary(calls.length, talkTime), style: context.text.caption),
            ],
          ),
        ),
        Card(
          child: calls.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Text(AppStrings.noCallsWithNumber, style: context.text.bodySecondary),
                )
              : Column(
                  children: [
                    for (var i = 0; i < calls.length; i++) ...[
                      // The line starts where the text starts, under the icon column.
                      if (i > 0) Divider(height: 1, indent: AppSpacing.lg * 2 + AppSpacing.iconMd),
                      _HistoryRow(call: calls[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// One call: type and talk time, the number used and the SIM on the left; time and day on the right.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.call});

  final CallLogEntry call;

  @override
  Widget build(BuildContext context) {
    final talkTime = CallLogFormatter.talkTime(call);
    final what = talkTime.isEmpty
        ? CallLogFormatter.label(call.type)
        : '${CallLogFormatter.label(call.type)} · $talkTime';
    final number = call.number.isEmpty ? null : PhoneNumberUtils.format(call.number);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: AppSpacing.xxs),
            child: Icon(
              CallLogFormatter.icon(call.type),
              size: AppSpacing.iconMd,
              color: CallLogFormatter.color(context, call.type),
            ),
          ),
          SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(what, style: context.text.bodyMedium),
                if (number != null) ...[
                  SizedBox(height: AppSpacing.xxs),
                  Text(number, style: context.text.listSubtitle),
                ],
                if (call.simSlot != null) ...[
                  SizedBox(height: AppSpacing.xxs),
                  SimLabel(slot: call.simSlot!, carrier: call.simName),
                ],
              ],
            ),
          ),
          SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(DateTimeUtils.time(call.date), style: context.text.bodyMedium),
              SizedBox(height: AppSpacing.xxs),
              Text(DateTimeUtils.dayLabel(call.date), style: context.text.caption),
            ],
          ),
        ],
      ),
    );
  }
}
