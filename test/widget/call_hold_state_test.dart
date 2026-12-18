import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/core/theme/app_colors.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/call_state.dart';
import 'package:calloud/features/call/bloc/in_call_ui_cubit.dart';
import 'package:calloud/features/call/view/ongoing_call_screen.dart';
import 'package:calloud/features/home/bloc/home_cubit.dart';

import '../helpers/test_helpers.dart';

class _Ui extends MockCubit<InCallUiState> implements InCallUiCubit {}

/// A connected call (active or on hold) for these tests.
PhoneCall _call(String id, String name, CallStatus status, {bool merging = false}) => PhoneCall(
  id: id,
  number: '98765000$id',
  name: name,
  nameSource: NameSource.contact,
  status: status,
  isIncoming: true,
  connectedAt: DateTime(2026, 12, 15, 10),
  canHold: true,
  canSwap: true,
  canMerge: true,
  isMerging: merging,
);

void main() {
  // Shows the in-call screen for the given calls.
  Future<void> show(WidgetTester tester, List<PhoneCall> calls) async {
    final callCubit = MockCallCubit();
    final ui = _Ui();
    whenListen(
      callCubit,
      const Stream<CallState>.empty(),
      initialState: CallState(snapshot: CallSnapshot(calls: calls)),
    );
    whenListen(ui, const Stream<InCallUiState>.empty(), initialState: const InCallUiState());
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CallCubit>.value(value: callCubit),
          BlocProvider<InCallUiCubit>.value(value: ui),
          BlocProvider<HomeCubit>(create: (_) => HomeCubit()),
        ],
        child: wrapScreen(const Scaffold(body: OngoingCallScreen())),
      ),
    );
    await tester.pump();
  }

  // The round background colour of the Hold button, found by its pause icon (white = switched on).
  Color holdButtonColor(WidgetTester tester) {
    final circle = find.ancestor(of: find.byIcon(Icons.pause_rounded), matching: find.byType(Material)).first;
    return tester.widget<Material>(circle).color!;
  }

  testWidgets('active call: Hold button is off and the other held call says "On hold"', (tester) async {
    await show(tester, [_call('1', 'Rahul', CallStatus.active), _call('2', 'Asha', CallStatus.holding)]);

    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text(AppStrings.hold), findsOneWidget);
    expect(holdButtonColor(tester), AppColors.callButton);
    expect(find.text(AppStrings.onHoldWith('Asha')), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
  });

  testWidgets('call on hold: status text, Hold button (lit, pause icon) and strip all say on hold', (tester) async {
    await show(tester, [_call('1', 'Rahul', CallStatus.holding), _call('2', 'Asha', CallStatus.holding)]);

    // Status under the name and the button label both read "On hold"; the button is switched on (white).
    expect(find.text(AppStrings.statusOnHold), findsNWidgets(2));
    expect(holdButtonColor(tester), AppColors.callButtonActive);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.text(AppStrings.onHoldWith('Asha')), findsOneWidget);
  });

  testWidgets('other call that is NOT on hold is never labelled "On hold"', (tester) async {
    await show(tester, [_call('1', 'Rahul', CallStatus.active), _call('2', 'Asha', CallStatus.active)]);

    expect(find.text(AppStrings.onHoldWith('Asha')), findsNothing);
    expect(find.text(AppStrings.otherCallWith('Asha', AppStrings.statusInCall)), findsOneWidget);
    expect(find.byIcon(Icons.phone_paused_rounded), findsNothing);
  });

  testWidgets('while the call is still ringing out, Keypad works (press # to skip operator messages); Hold stays off', (
    tester,
  ) async {
    await show(tester, [_call('1', 'Rahul', CallStatus.dialing)]);

    // Faded buttons (opacity 0.4) are switched off.
    double opacityOf(String label) =>
        tester.widget<Opacity>(find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first).opacity;
    expect(opacityOf(AppStrings.keypad), 1);
    expect(opacityOf(AppStrings.hold), 0.4);
    expect(opacityOf(AppStrings.addCall), 0.4);
  });

  testWidgets('while the network is merging, Merge reads "Merging…" and cannot be tapped again', (tester) async {
    double opacityOf(String label) =>
        tester.widget<Opacity>(find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first).opacity;

    await show(tester, [_call('1', 'Rahul', CallStatus.active), _call('2', 'Asha', CallStatus.holding)]);
    expect(find.text(AppStrings.merge), findsOneWidget);
    expect(opacityOf(AppStrings.merge), 1);

    await show(tester, [
      _call('1', 'Rahul', CallStatus.active, merging: true),
      _call('2', 'Asha', CallStatus.holding, merging: true),
    ]);
    expect(find.text(AppStrings.merge), findsNothing);
    expect(find.text(AppStrings.merging), findsOneWidget);
    expect(opacityOf(AppStrings.merging), 0.4);
  });
}
