import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/call_log_entry.dart';

/// Turns a call history entry into the icon, colour and text shown in the list.
class CallLogFormatter {
  CallLogFormatter._();

  static IconData icon(CallLogType type) => switch (type) {
    CallLogType.incoming => Icons.call_received_rounded,
    CallLogType.outgoing => Icons.call_made_rounded,
    CallLogType.missed => Icons.call_missed_rounded,
    CallLogType.rejected => Icons.call_end_rounded,
    CallLogType.blocked => Icons.block_rounded,
    CallLogType.voicemail => Icons.voicemail_rounded,
    CallLogType.other => Icons.call_rounded,
  };

  static Color color(BuildContext context, CallLogType type) => switch (type) {
    CallLogType.incoming => AppColors.accept,
    CallLogType.outgoing => context.palette.accent,
    CallLogType.missed || CallLogType.rejected || CallLogType.blocked => AppColors.reject,
    _ => context.palette.textSecondary,
  };

  static String label(CallLogType type) => switch (type) {
    CallLogType.incoming => AppStrings.callTypeIncoming,
    CallLogType.outgoing => AppStrings.callTypeOutgoing,
    CallLogType.missed => AppStrings.callTypeMissed,
    CallLogType.rejected => AppStrings.callTypeDeclined,
    CallLogType.blocked => AppStrings.callTypeBlocked,
    CallLogType.voicemail => AppStrings.callTypeVoicemail,
    CallLogType.other => AppStrings.callTypeOther,
  };

  /// Main line: contact name, otherwise the number, otherwise "Private number".
  static String title(CallLogEntry entry) {
    if (entry.name != null) return entry.name!;
    if (entry.isPrivate || entry.number.isEmpty) return AppStrings.privateNumber;
    return PhoneNumberUtils.format(entry.number);
  }

  /// Type line: "Incoming · 2m 05s" (talk time only for calls that were actually answered).
  /// The time sits at the top right of the card and the day in the heading above it.
  static String subtitle(CallLogEntry entry) {
    final duration = talkTime(entry);
    return duration.isEmpty ? label(entry.type) : '${label(entry.type)} · $duration';
  }

  /// Time of day shown at the top right of the card, e.g. "10:42 AM".
  static String time(CallLogEntry entry) => DateTimeUtils.time(entry.date);

  /// How long the call was talked for ("2m 05s"), or empty when it never connected.
  static String talkTime(CallLogEntry entry) =>
      wasAnswered(entry.type) ? DateTimeUtils.shortDuration(entry.duration) : '';

  /// Missed, rejected and blocked calls never connected, so Android's "duration" there is only ringing time.
  static bool wasAnswered(CallLogType type) =>
      type == CallLogType.incoming || type == CallLogType.outgoing || type == CallLogType.other;
}
