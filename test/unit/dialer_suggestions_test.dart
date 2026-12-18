import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/contact.dart';
import 'package:calloud/features/dialer/helpers/dialer_suggestions.dart';

import '../helpers/test_helpers.dart';

void main() {
  const contacts = [
    Contact(
      id: '1',
      name: 'Rahul Sharma',
      phones: [ContactPhone(number: '+91 98765 43210', label: 'Mobile')],
    ),
    Contact(
      id: '2',
      name: 'Neha Verma',
      phones: [ContactPhone(number: '90000 11111', label: 'Mobile')],
    ),
    Contact(
      id: '3',
      name: 'Pradeep Bhai',
      phones: [ContactPhone(number: '91234 56789', label: 'Work')],
    ),
    Contact(id: '4', name: 'No Number', phones: []),
  ];

  test('typed digits match part of a saved number', () {
    final found = DialerSuggestions.find(contacts, '98765');
    expect(found.map((s) => s.name), ['Rahul Sharma']);
    expect(found.single.number, '+91 98765 43210');
  });

  test('typed digits match a name on the keypad letters (Rahul = 72485, Verma = 83762)', () {
    expect(DialerSuggestions.find(contacts, '7248').map((s) => s.name), ['Rahul Sharma']);
    expect(DialerSuggestions.find(contacts, '8376').map((s) => s.name), ['Neha Verma']);
  });

  test('nothing is suggested for a single digit, and contacts without a number are skipped', () {
    expect(DialerSuggestions.find(contacts, '9'), isEmpty);
    expect(DialerSuggestions.find(contacts, '66').map((s) => s.name), isNot(contains('No Number')));
  });

  test('the saved name is found for an exact number in any format', () {
    expect(DialerSuggestions.exactName(contacts, '09876543210'), 'Rahul Sharma');
    expect(DialerSuggestions.exactName(contacts, '9876543'), isNull);
  });

  test('redial uses the newest outgoing call', () {
    final history = [
      logEntry('1', '9000000001', type: CallLogType.incoming),
      logEntry('2', '9000000002', type: CallLogType.outgoing),
      logEntry('3', '9000000003', type: CallLogType.outgoing),
    ];
    expect(DialerSuggestions.lastDialed(history), '9000000002');
    expect(DialerSuggestions.lastDialed([logEntry('1', '9000000001', type: CallLogType.missed)]), isNull);
  });
}
