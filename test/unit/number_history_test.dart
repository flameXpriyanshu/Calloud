import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/constants/app_constants.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/features/call_details/helpers/number_history.dart';

import '../helpers/test_helpers.dart';

void main() {
  final entries = [
    logEntry('1', '+91 98765 43210', type: CallLogType.incoming, duration: const Duration(minutes: 2)),
    logEntry('2', '9000000001'),
    logEntry('3', '098765-43210', type: CallLogType.missed, duration: const Duration(seconds: 30)),
    logEntry('4', '9876543210', type: CallLogType.outgoing, duration: const Duration(seconds: 45)),
  ];

  test('finds every call with a number however it was written', () {
    expect(NumberHistory.calls(entries, ['98765 43210']).map((c) => c.id), ['1', '3', '4']);
  });

  test('a contact with several numbers gets the calls of all of them', () {
    expect(NumberHistory.calls(entries, ['9876543210', '9000000001']).map((c) => c.id), ['1', '2', '3', '4']);
  });

  test('shows at most the newest 50 calls; the oldest drop off the end', () {
    final start = DateTime(2026, 12, 16, 12);
    // 60 calls with one person, newest first, mixing incoming and outgoing.
    final many = List.generate(
      60,
      (i) => logEntry(
        'c$i',
        '9876543210',
        type: i.isEven ? CallLogType.incoming : CallLogType.outgoing,
        date: start.subtract(Duration(hours: i)),
      ),
    );
    final calls = NumberHistory.calls(many, ['9876543210']);
    expect(calls.length, AppConstants.maxCallsPerPerson);
    expect(calls.length, 50);
    expect(calls.first.id, 'c0');
    expect(calls.last.id, 'c49');
    expect(calls.map((c) => c.id), isNot(contains('c50')));
  });

  test('an empty number has no history', () {
    expect(NumberHistory.calls(entries, ['']), isEmpty);
  });

  test('talk time adds up answered calls only (missed ringing time does not count)', () {
    final calls = NumberHistory.calls(entries, ['9876543210']);
    expect(NumberHistory.talkTime(calls), const Duration(minutes: 2, seconds: 45));
  });
}
