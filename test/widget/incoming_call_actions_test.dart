import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/in_call_ui_cubit.dart';
import 'package:calloud/features/incoming_call/view/incoming_call_screen.dart';

import '../helpers/test_helpers.dart';

void main() {
  late StreamController<CallSnapshot> updates;
  late MockCallRepository repo;
  late CallCubit calls;
  late InCallUiCubit ui;

  setUp(() {
    updates = StreamController<CallSnapshot>.broadcast();
    repo = callRepositoryWithStream(updates);
    when(() => repo.hideIncomingCall()).thenAnswer((_) async => true);
    when(() => repo.rejectWithMessage(any(), any())).thenAnswer((_) async => true);
    when(() => repo.silenceRinging()).thenAnswer((_) async => true);
    calls = CallCubit(repo);
    ui = InCallUiCubit(calls);
  });

  tearDown(() async {
    unawaited(ui.close());
    unawaited(calls.close());
    await updates.close();
  });

  Future<void> show(WidgetTester tester, CallSnapshot snapshot) async {
    // A phone screen in portrait (the app is portrait only).
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Like Android's "Remove animations": the ringing bubbles stay still, so pumpAndSettle can finish.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    updates.add(snapshot);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CallCubit>.value(value: calls),
          BlocProvider<InCallUiCubit>.value(value: ui),
        ],
        child: wrapScreen(const Scaffold(body: IncomingCallScreen())),
      ),
    );
    await tester.pump();
  }

  testWidgets('a phone call offers Hide and Message; Hide puts the screen away', (tester) async {
    await show(tester, CallSnapshot(calls: [ringingCall()]));
    expect(find.text(AppStrings.hideIncoming), findsOneWidget);
    expect(find.text(AppStrings.replyWithMessage), findsOneWidget);

    await tester.tap(find.text(AppStrings.hideIncoming));
    await tester.pump();
    verify(() => repo.hideIncomingCall()).called(1);
    expect(InCallUiCubit.shouldShowCallScreen(calls.state, ui.state), isFalse);
  });

  testWidgets('Silence stops the ringtone only; the button then reads Silenced and the call still rings', (
    tester,
  ) async {
    final call = ringingCall();
    await show(tester, CallSnapshot(calls: [call]));
    await tester.tap(find.text(AppStrings.silenceRinging));
    await tester.pump();
    verify(() => repo.silenceRinging()).called(1);

    // Android reports the call as silenced (still ringing).
    updates.add(
      CallSnapshot(
        calls: [
          PhoneCall(
            id: call.id,
            number: call.number,
            name: call.name,
            nameSource: call.nameSource,
            status: call.status,
            isIncoming: true,
            isSilenced: true,
          ),
        ],
      ),
    );
    // The update arrives on the real event loop (the stream was made outside the test's fake clock).
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    expect(find.text(AppStrings.silenceRinging), findsNothing);
    expect(find.text(AppStrings.silenced), findsOneWidget);
    expect(find.text(AppStrings.swipeToAnswer), findsOneWidget);
    await tester.tap(find.text(AppStrings.silenced));
    await tester.pump();
    verifyNever(() => repo.silenceRinging());
  });

  testWidgets('Message declines the call with the chosen text', (tester) async {
    await show(tester, CallSnapshot(calls: [ringingCall()]));
    await tester.tap(find.text(AppStrings.replyWithMessage));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.quickReplyTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.quickReplies.first));
    await tester.pumpAndSettle();
    verify(() => repo.rejectWithMessage('call_1', AppStrings.quickReplies.first)).called(1);
  });

  testWidgets('call waiting cannot be hidden', (tester) async {
    const active = PhoneCall(
      id: 'call_0',
      number: '9000000000',
      name: null,
      nameSource: NameSource.unknown,
      status: CallStatus.active,
      isIncoming: false,
    );
    await show(tester, CallSnapshot(calls: [active, ringingCall()]));
    expect(find.text(AppStrings.callWaiting), findsOneWidget);
    expect(find.text(AppStrings.hideIncoming), findsNothing);
  });

  testWidgets('a WhatsApp call can be hidden but has no SMS reply', (tester) async {
    await show(
      tester,
      const CallSnapshot(
        whatsAppCall: WhatsAppCall(id: 'wa_1', name: 'Neha'),
      ),
    );
    expect(find.text(AppStrings.hideIncoming), findsOneWidget);
    expect(find.text(AppStrings.replyWithMessage), findsNothing);
    // WhatsApp plays its own ringtone, which this app cannot stop.
    expect(find.text(AppStrings.silenceRinging), findsNothing);
  });

  testWidgets('a private number has no Message button', (tester) async {
    const hidden = PhoneCall(
      id: 'call_1',
      number: '',
      name: null,
      nameSource: NameSource.unknown,
      status: CallStatus.ringing,
      isIncoming: true,
      isPrivate: true,
    );
    await show(tester, const CallSnapshot(calls: [hidden]));
    expect(find.text(AppStrings.replyWithMessage), findsNothing);
  });
}
