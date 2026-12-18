import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';

void main() {
  test('reads a WhatsApp call sent by Android', () {
    final entry = WhatsAppCallEntry.fromMap({
      'id': 'wa_7',
      'name': 'Asha',
      'number': '+919876543210',
      'package': 'com.whatsapp',
      'outcome': 'answered',
      'timestamp': DateTime(2026, 12, 15, 9).millisecondsSinceEpoch,
    });
    expect(entry.id, 'wa_7');
    expect(entry.name, 'Asha');
    expect(entry.number, '+919876543210');
    expect(entry.packageName, 'com.whatsapp');
    expect(entry.outcome, WhatsAppCallOutcome.answered);
    expect(entry.time, DateTime(2026, 12, 15, 9));
  });

  test('declined, missed and outgoing are kept apart; anything unexpected counts as missed', () {
    WhatsAppCallOutcome outcomeOf(String text) =>
        WhatsAppCallEntry.fromMap({'id': '1', 'outcome': text, 'timestamp': 0}).outcome;
    expect(outcomeOf('declined'), WhatsAppCallOutcome.declined);
    expect(outcomeOf('outgoing'), WhatsAppCallOutcome.outgoing);
    expect(outcomeOf('missed'), WhatsAppCallOutcome.missed);
    expect(outcomeOf('something new'), WhatsAppCallOutcome.missed);
  });

  test('a caller with no saved name or number stays empty instead of crashing', () {
    final entry = WhatsAppCallEntry.fromMap({'id': '1', 'outcome': 'missed', 'timestamp': 0});
    expect(entry.name, isNull);
    expect(entry.number, isNull);
    expect(entry.packageName, isNull);
  });
}
