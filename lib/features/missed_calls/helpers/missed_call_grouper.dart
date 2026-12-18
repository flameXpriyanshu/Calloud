import 'package:equatable/equatable.dart';

import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/missed_call.dart';

/// Missed calls from the same person, shown as one row with a count and every call's time.
class MissedCallGroup extends Equatable {
  const MissedCallGroup({required this.key, required this.calls});

  /// Stable id of the group (type + caller).
  final String key;

  /// Every missed call from this caller, newest first (never empty).
  final List<MissedCall> calls;

  /// The newest missed call in the group (used for name and number).
  MissedCall get latest => calls.first;
  int get count => calls.length;

  MissedCallType get type => latest.type;

  @override
  List<Object?> get props => [key, calls];
}

/// Splits missed calls into phone and WhatsApp groups, one row per caller, newest first.
class MissedCallGrouper {
  MissedCallGrouper._();

  static List<MissedCallGroup> group(List<MissedCall> calls, MissedCallType type) {
    final groups = <String, List<MissedCall>>{};
    for (final call in calls.where((c) => c.type == type)) {
      groups.putIfAbsent(_callerKey(call), () => []).add(call);
    }
    final result = groups.entries.map((entry) {
      final sorted = [...entry.value]..sort((a, b) => b.time.compareTo(a.time));
      return MissedCallGroup(key: '${type.name}:${entry.key}', calls: sorted);
    }).toList()..sort((a, b) => b.latest.time.compareTo(a.latest.time));
    return result;
  }

  // Same number (or same name when there is no number) means the same caller.
  static String _callerKey(MissedCall call) {
    final numberKey = PhoneNumberUtils.matchKey(call.number ?? '');
    if (numberKey.isNotEmpty) return 'n:$numberKey';
    return 'name:${(call.name ?? '').trim().toLowerCase()}';
  }
}
