import '../../../core/constants/app_strings.dart';
import '../../../data/models/call_log_entry.dart';
import '../../../data/models/whatsapp_call_entry.dart';

/// Which phone calls Recents lists: all of them, or only missed, incoming or outgoing ones.
enum CallLogFilter { all, missed, incoming, outgoing }

/// Decides which calls belong to each Recents filter.
class CallLogFilters {
  CallLogFilters._();

  /// The calls that belong to [filter], in the same order.
  static List<CallLogEntry> apply(List<CallLogEntry> entries, CallLogFilter filter) =>
      filter == CallLogFilter.all ? entries : entries.where((entry) => matches(entry.type, filter)).toList();

  /// Incoming covers every call that came in and was not missed: answered, declined, blocked and voicemail.
  static bool matches(CallLogType type, CallLogFilter filter) => switch (filter) {
    CallLogFilter.all => true,
    CallLogFilter.missed => type == CallLogType.missed,
    CallLogFilter.incoming =>
      type == CallLogType.incoming ||
          type == CallLogType.rejected ||
          type == CallLogType.blocked ||
          type == CallLogType.voicemail,
    CallLogFilter.outgoing => type == CallLogType.outgoing,
  };

  static String label(CallLogFilter filter) => switch (filter) {
    CallLogFilter.all => AppStrings.filterAll,
    CallLogFilter.missed => AppStrings.callTypeMissed,
    CallLogFilter.incoming => AppStrings.callTypeIncoming,
    CallLogFilter.outgoing => AppStrings.callTypeOutgoing,
  };

  /// Text for an empty filtered list, e.g. "No missed calls".
  static String emptyTitle(CallLogFilter filter) => switch (filter) {
    CallLogFilter.all => AppStrings.noCallHistory,
    CallLogFilter.missed => AppStrings.noMissedCallsInHistory,
    CallLogFilter.incoming => AppStrings.noIncomingCalls,
    CallLogFilter.outgoing => AppStrings.noOutgoingCalls,
  };
}

/// The same four filters for WhatsApp calls, so both Recents lists work alike.
class WhatsAppCallFilters {
  WhatsAppCallFilters._();

  /// The WhatsApp calls that belong to [filter], in the same order (answered and declined calls count as incoming).
  static List<WhatsAppCallEntry> apply(List<WhatsAppCallEntry> entries, CallLogFilter filter) =>
      filter == CallLogFilter.all
      ? entries
      : entries.where((entry) => CallLogFilters.matches(entry.type, filter)).toList();

  /// Text for an empty filtered list, e.g. "No missed WhatsApp calls".
  static String emptyTitle(CallLogFilter filter) => switch (filter) {
    CallLogFilter.all => AppStrings.noWhatsAppHistory,
    CallLogFilter.missed => AppStrings.noMissedWhatsAppCalls,
    CallLogFilter.incoming => AppStrings.noIncomingWhatsAppCalls,
    CallLogFilter.outgoing => AppStrings.noOutgoingWhatsAppCalls,
  };
}
