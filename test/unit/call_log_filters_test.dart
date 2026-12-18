import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/features/call_logs/helpers/call_log_filters.dart';

import '../helpers/test_helpers.dart';

void main() {
  final calls = [
    logEntry('1', '9000000001', type: CallLogType.incoming),
    logEntry('2', '9000000002', type: CallLogType.missed),
    logEntry('3', '9000000003', type: CallLogType.outgoing),
    logEntry('4', '9000000004', type: CallLogType.rejected),
    logEntry('5', '9000000005', type: CallLogType.blocked),
  ];

  List<String> ids(CallLogFilter filter) => CallLogFilters.apply(calls, filter).map((c) => c.id).toList();

  test('All keeps every call in order', () {
    expect(ids(CallLogFilter.all), ['1', '2', '3', '4', '5']);
  });

  test('Missed lists only missed calls', () {
    expect(ids(CallLogFilter.missed), ['2']);
  });

  test('Incoming lists every call that came in and was not missed (answered, declined, blocked)', () {
    expect(ids(CallLogFilter.incoming), ['1', '4', '5']);
  });

  test('Outgoing lists only calls the user made', () {
    expect(ids(CallLogFilter.outgoing), ['3']);
  });
}
