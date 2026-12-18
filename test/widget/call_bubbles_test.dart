import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/features/call/widgets/call_bubbles.dart';

void main() {
  Widget bubbles(CallerPulse pulse) => MaterialApp(
    home: CallBackdrop(
      colors: const [Colors.black, Colors.blue],
      child: Center(
        child: BubblingAvatar(size: 100, pulse: pulse, child: const SizedBox.square(dimension: 100)),
      ),
    ),
  );

  testWidgets('ringing and talking keep the bubbles moving', (tester) async {
    for (final pulse in [CallerPulse.ripple, CallerPulse.glow]) {
      await tester.pumpWidget(bubbles(pulse));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.hasScheduledFrame, isTrue, reason: '$pulse should animate');
      expect(tester.takeException(), isNull);
    }
    // The bubble area is a little wider than the photo, so nothing around it is pushed off screen.
    expect(tester.getSize(find.byType(BubblingAvatar)).width, 100 * BubblingAvatar.spread);
  });

  testWidgets('with Android\'s "Remove animations" on, nothing moves', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(bubbles(CallerPulse.ripple));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a call on hold or ended shows a still halo only', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: BubblingAvatar(size: 100, pulse: CallerPulse.still, child: const SizedBox.square(dimension: 100)),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
