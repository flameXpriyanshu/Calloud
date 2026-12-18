import '../../../core/constants/app_constants.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/call_log_entry.dart';
import '../../call_logs/helpers/call_log_formatter.dart';

/// Picks out the calls with one person and adds up how long you talked.
class NumberHistory {
  NumberHistory._();

  /// The newest calls with any of these numbers (at most [AppConstants.maxCallsPerPerson]), newest first.
  /// When a new call comes in, the oldest one drops off the end.
  static List<CallLogEntry> calls(List<CallLogEntry> entries, List<String> numbers) {
    final keys = numbers.map(PhoneNumberUtils.matchKey).where((key) => key.isNotEmpty).toSet();
    if (keys.isEmpty) return const [];
    return entries
        .where((entry) => keys.contains(PhoneNumberUtils.matchKey(entry.number)))
        .take(AppConstants.maxCallsPerPerson)
        .toList();
  }

  /// Total time talked on these calls (missed, declined and blocked calls never count).
  static Duration talkTime(List<CallLogEntry> calls) => calls
      .where((call) => CallLogFormatter.wasAnswered(call.type))
      .fold(Duration.zero, (total, call) => total + call.duration);
}
