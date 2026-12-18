import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/missed_call.dart';
import 'package:calloud/features/missed_calls/helpers/missed_call_grouper.dart';

import '../helpers/test_helpers.dart';

void main() {
  final calls = [
    missed('1', MissedCallType.phone, number: '+91 98765 43210', minutesAgo: 30),
    missed('2', MissedCallType.phone, number: '09876543210', minutesAgo: 5),
    missed('3', MissedCallType.phone, number: '9000000000', minutesAgo: 10),
    missed('4', MissedCallType.whatsApp, name: 'Neha', minutesAgo: 1),
    missed('5', MissedCallType.whatsApp, name: 'neha ', minutesAgo: 20),
  ];

  test('groups phone calls by number and keeps newest first', () {
    final groups = MissedCallGrouper.group(calls, MissedCallType.phone);
    expect(groups, hasLength(2));
    expect(groups.first.count, 2);
    expect(groups.first.latest.id, '2');
    expect(groups.last.latest.id, '3');
    // Every call stays in the group (newest first), so the summary can show each one's time.
    expect(groups.first.calls.map((c) => c.id), ['2', '1']);
  });

  test('groups WhatsApp calls by name when there is no number', () {
    final groups = MissedCallGrouper.group(calls, MissedCallType.whatsApp);
    expect(groups, hasLength(1));
    expect(groups.single.count, 2);
    expect(groups.single.type, MissedCallType.whatsApp);
  });
}
