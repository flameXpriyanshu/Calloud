import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/in_call_ui_cubit.dart';
import 'package:calloud/features/call/helpers/call_controls.dart';

import '../helpers/test_helpers.dart';

PhoneCall _call(CallStatus status) => PhoneCall(
  id: 'call_1',
  number: '9876543210',
  name: 'Rahul',
  nameSource: NameSource.contact,
  status: status,
  isIncoming: false,
  canHold: true,
);

void main() {
  late StreamController<CallSnapshot> updates;
  late MockCallRepository repo;

  setUp(() {
    updates = StreamController<CallSnapshot>.broadcast();
    repo = callRepositoryWithStream(updates);
    when(() => repo.setHold(any(), hold: any(named: 'hold'))).thenAnswer((_) async => true);
  });

  tearDown(() => updates.close());

  Future<void> report(CallStatus status) async {
    updates.add(CallSnapshot(calls: [_call(status)]));
    await Future<void>.delayed(Duration.zero);
  }

  String holdLabel(CallCubit cubit) {
    final ui = InCallUiCubit(cubit);
    final controls = CallControlsBuilder.build(
      calls: cubit.state,
      call: cubit.state.calls.single,
      callCubit: cubit,
      uiCubit: ui,
      onAddCall: () {},
      keypadVisible: false,
    );
    ui.close();
    return controls.firstWhere((c) => c.icon == Icons.pause_rounded).label;
  }

  test('Hold lights up at once, then settles when the network confirms; Resume does the same', () async {
    final cubit = CallCubit(repo);
    await report(CallStatus.active);

    // Tapped: the button changes before Android answers.
    final tap = cubit.toggleHold(cubit.state.calls.single);
    expect(cubit.state.showsHeld(cubit.state.calls.single), isTrue);
    expect(holdLabel(cubit), AppStrings.holding);
    await tap;
    verify(() => repo.setHold('call_1', hold: true)).called(1);

    // The network confirms the hold.
    await report(CallStatus.holding);
    expect(cubit.state.isHoldPending(cubit.state.calls.single), isFalse);
    expect(holdLabel(cubit), AppStrings.statusOnHold);

    // Resume: unlit at once, then confirmed.
    unawaited(cubit.toggleHold(cubit.state.calls.single));
    expect(cubit.state.showsHeld(cubit.state.calls.single), isFalse);
    expect(holdLabel(cubit), AppStrings.resuming);
    await report(CallStatus.active);
    expect(holdLabel(cubit), AppStrings.hold);
    verify(() => repo.setHold('call_1', hold: false)).called(1);

    // Hold never touches the microphone.
    verifyNever(() => repo.setMuted(any()));
    await cubit.close();
  });

  test('if the network never puts the call on hold, the button goes back to the real state', () async {
    final cubit = CallCubit(repo, holdWait: const Duration(milliseconds: 50));
    await report(CallStatus.active);
    await cubit.toggleHold(cubit.state.calls.single);
    expect(cubit.state.showsHeld(cubit.state.calls.single), isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(cubit.state.isHoldPending(cubit.state.calls.single), isFalse);
    expect(cubit.state.showsHeld(cubit.state.calls.single), isFalse);
    await cubit.close();
  });

  test('a Hold request Android could not send is dropped straight away', () async {
    when(() => repo.setHold(any(), hold: any(named: 'hold'))).thenAnswer((_) async => false);
    final cubit = CallCubit(repo);
    await report(CallStatus.active);
    await cubit.toggleHold(cubit.state.calls.single);
    expect(cubit.state.isHoldPending(cubit.state.calls.single), isFalse);
    expect(cubit.state.showsHeld(cubit.state.calls.single), isFalse);
    await cubit.close();
  });
}
