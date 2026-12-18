import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/features/dialer/widgets/dial_pad.dart';

import '../helpers/test_helpers.dart';

void main() {
  testWidgets('during a call a key tone starts on touch and stops only when the finger lifts', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: DialPad(dark: true, onKeyDown: (digit) => events.add('down $digit'), onKeyUp: () => events.add('up')),
        ),
      ),
    );

    // Pressing and holding # (to skip an operator's pre-call message): the tone starts at once and keeps going.
    final press = await tester.startGesture(tester.getCenter(find.text('#')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(events, ['down #']);

    await press.up();
    await tester.pump();
    expect(events, ['down #', 'up']);
  });

  testWidgets('a finger that slides off still stops the tone', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: DialPad(dark: true, onKeyDown: (digit) => events.add('down $digit'), onKeyUp: () => events.add('up')),
        ),
      ),
    );
    final press = await tester.startGesture(tester.getCenter(find.text('5')));
    await press.cancel();
    await tester.pump();
    expect(events, ['down 5', 'up']);
  });

  testWidgets('the Keypad tab still types on tap', (tester) async {
    final typed = <String>[];
    await tester.pumpWidget(wrapScreen(Scaffold(body: DialPad(onKey: typed.add))));
    await tester.tap(find.text('7'));
    await tester.pump();
    expect(typed, ['7']);
  });
}
