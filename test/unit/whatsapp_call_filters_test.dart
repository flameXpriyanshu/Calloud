import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';
import 'package:calloud/features/call_logs/helpers/call_log_filters.dart';

import '../helpers/test_helpers.dart';

void main() {
  final calls = [
    waEntry('1', name: 'A', outcome: WhatsAppCallOutcome.missed),
    waEntry('2', name: 'B', outcome: WhatsAppCallOutcome.answered),
    waEntry('3', name: 'C', outcome: WhatsAppCallOutcome.declined),
    waEntry('4', name: 'D', outcome: WhatsAppCallOutcome.missed),
    waEntry('5', name: 'E', outcome: WhatsAppCallOutcome.outgoing),
  ];

  List<String> ids(CallLogFilter filter) => WhatsAppCallFilters.apply(calls, filter).map((c) => c.id).toList();

  test('WhatsApp uses the phone filters: answered and declined calls are incoming', () {
    expect(ids(CallLogFilter.all), ['1', '2', '3', '4', '5']);
    expect(ids(CallLogFilter.missed), ['1', '4']);
    expect(ids(CallLogFilter.incoming), ['2', '3']);
    expect(ids(CallLogFilter.outgoing), ['5']);
  });

  test('each WhatsApp outcome reads like the matching phone call type', () {
    CallLogType typeOf(WhatsAppCallOutcome outcome) => waEntry('1', outcome: outcome).type;
    expect(typeOf(WhatsAppCallOutcome.answered), CallLogType.incoming);
    expect(typeOf(WhatsAppCallOutcome.declined), CallLogType.rejected);
    expect(typeOf(WhatsAppCallOutcome.missed), CallLogType.missed);
    expect(typeOf(WhatsAppCallOutcome.outgoing), CallLogType.outgoing);
  });

  test('empty texts', () {
    expect(WhatsAppCallFilters.emptyTitle(CallLogFilter.all), AppStrings.noWhatsAppHistory);
    expect(WhatsAppCallFilters.emptyTitle(CallLogFilter.missed), AppStrings.noMissedWhatsAppCalls);
    expect(WhatsAppCallFilters.emptyTitle(CallLogFilter.incoming), AppStrings.noIncomingWhatsAppCalls);
    expect(WhatsAppCallFilters.emptyTitle(CallLogFilter.outgoing), AppStrings.noOutgoingWhatsAppCalls);
  });
}
