import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/features/incoming_call/widgets/swipe_to_answer.dart';

import '../helpers/test_helpers.dart';

void main() {
  Future<int Function()> pumpSwipe(WidgetTester tester) async {
    var answered = 0;
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: Center(
            child: SizedBox(width: 340, child: SwipeToAnswer(onAnswered: () => answered++)),
          ),
        ),
      ),
    );
    return () => answered;
  }

  const knob = ValueKey('swipe-answer-knob');

  testWidgets('swiping left to right answers once', (tester) async {
    final answered = await pumpSwipe(tester);
    await tester.drag(find.byKey(knob), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(answered(), 1);

    await tester.drag(find.byKey(knob), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(answered(), 1);
  });

  testWidgets('a short swipe does not answer and slides back', (tester) async {
    final answered = await pumpSwipe(tester);
    final start = tester.getTopLeft(find.byKey(knob));
    await tester.drag(find.byKey(knob), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(answered(), 0);
    expect(tester.getTopLeft(find.byKey(knob)), start);
  });

  testWidgets('closing the screen without swiping (answered by button or Volume Up) is safe', (tester) async {
    final answered = await pumpSwipe(tester);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
    expect(answered(), 0);
  });
}
