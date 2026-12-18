import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/in_call_ui_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  test('a new ringing call brings back a minimised call screen; ending calls resets it', () async {
    final updates = StreamController<CallSnapshot>.broadcast();
    final calls = CallCubit(callRepositoryWithStream(updates));
    final ui = InCallUiCubit(calls);

    const active = PhoneCall(
      id: 'call_1',
      number: '1',
      name: null,
      nameSource: NameSource.unknown,
      status: CallStatus.active,
      isIncoming: false,
    );
    updates.add(const CallSnapshot(calls: [active]));
    await pumpEventQueue();
    ui
      ..minimize()
      ..toggleKeypad()
      ..addDigit('5');
    expect(ui.state.minimized, isTrue);
    expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isFalse);

    updates.add(
      CallSnapshot(
        calls: [
          active,
          ringingCall(id: 'call_2'),
        ],
      ),
    );
    await pumpEventQueue();
    expect(ui.state.minimized, isFalse);
    expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isTrue);
    expect(calls.state.isCallWaiting, isTrue);

    updates.add(CallSnapshot.empty);
    await pumpEventQueue();
    expect(ui.state, const InCallUiState());

    await ui.close();
    await calls.close();
    await updates.close();
  });

  group('hiding a ringing call', () {
    late StreamController<CallSnapshot> updates;
    late MockCallRepository repo;
    late CallCubit calls;
    late InCallUiCubit ui;

    setUp(() {
      updates = StreamController<CallSnapshot>.broadcast();
      repo = callRepositoryWithStream(updates);
      when(() => repo.hideIncomingCall()).thenAnswer((_) async => true);
      calls = CallCubit(repo);
      ui = InCallUiCubit(calls);
    });

    tearDown(() async {
      await ui.close();
      await calls.close();
      await updates.close();
    });

    test('Hide puts the incoming screen away while the call keeps ringing, and tells Android', () async {
      updates.add(CallSnapshot(calls: [ringingCall(id: 'call_1')]));
      await pumpEventQueue();
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isTrue);

      await ui.hideIncoming();
      verify(() => repo.hideIncomingCall()).called(1);
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isFalse);
      expect(InCallUiCubit.shouldShowReturnBanner(calls.state, ui.state), isTrue);

      // The same call ringing on (e.g. a refreshed snapshot) does not pop the screen back up.
      updates.add(
        CallSnapshot(
          calls: [ringingCall(id: 'call_1', name: 'Rahul')],
        ),
      );
      await pumpEventQueue();
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isFalse);

      // Tapping the banner or the notification brings it back.
      ui.restore();
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isTrue);
    });

    test('a different call ringing shows the screen again', () async {
      updates.add(CallSnapshot(calls: [ringingCall(id: 'call_1')]));
      await pumpEventQueue();
      await ui.hideIncoming();
      updates.add(const CallSnapshot());
      await pumpEventQueue();
      updates.add(CallSnapshot(calls: [ringingCall(id: 'call_2')]));
      await pumpEventQueue();
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isTrue);
    });

    test('a hidden call answered in the background leaves a "return to your call" banner', () async {
      updates.add(CallSnapshot(calls: [ringingCall(id: 'call_1')]));
      await pumpEventQueue();
      await ui.hideIncoming();
      updates.add(
        const CallSnapshot(
          calls: [
            PhoneCall(
              id: 'call_1',
              number: '9876543210',
              name: null,
              nameSource: NameSource.unknown,
              status: CallStatus.active,
              isIncoming: true,
            ),
          ],
        ),
      );
      await pumpEventQueue();
      expect(ui.state.hiddenRingingKey, isEmpty);
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isFalse);
      expect(InCallUiCubit.shouldShowReturnBanner(calls.state, ui.state), isTrue);
    });

    test('call waiting cannot be hidden', () async {
      const active = PhoneCall(
        id: 'call_1',
        number: '1',
        name: null,
        nameSource: NameSource.unknown,
        status: CallStatus.active,
        isIncoming: false,
      );
      updates.add(
        CallSnapshot(
          calls: [
            active,
            ringingCall(id: 'call_2'),
          ],
        ),
      );
      await pumpEventQueue();
      expect(InCallUiCubit.canHideRinging(calls.state), isFalse);
      await ui.hideIncoming();
      verifyNever(() => repo.hideIncomingCall());
      expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isTrue);
    });
  });
}
