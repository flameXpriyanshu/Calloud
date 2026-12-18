import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/app/app_shell.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/core/responsive/responsive.dart';
import 'package:calloud/core/theme/app_theme.dart';
import 'package:calloud/core/utils/load_status.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/data/models/missed_call.dart';
import 'package:calloud/data/models/setup_status.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/in_call_ui_cubit.dart';
import 'package:calloud/features/call/view/ongoing_call_screen.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';
import 'package:calloud/features/contacts/bloc/contacts_cubit.dart';
import 'package:calloud/features/dialer/bloc/dialer_cubit.dart';
import 'package:calloud/features/home/bloc/home_cubit.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';
import 'package:calloud/features/missed_calls/view/missed_calls_screen.dart';
import 'package:calloud/features/setup/bloc/setup_cubit.dart';

import '../helpers/test_helpers.dart';

class _Setup extends MockCubit<SetupState> implements SetupCubit {}

class _Logs extends MockCubit<CallLogsState> implements CallLogsCubit {}

class _Contacts extends MockCubit<ContactsState> implements ContactsCubit {}

class _Blocked extends MockCubit<BlockedNumbersState> implements BlockedNumbersCubit {}

class _Home extends MockCubit<HomeTab> implements HomeCubit {}

class _Dialer extends MockCubit<String> implements DialerCubit {}

PhoneCall liveCall(String number, CallStatus status) => PhoneCall(
  id: 'call_$number',
  number: number,
  name: null,
  nameSource: NameSource.unknown,
  status: status,
  isIncoming: false,
  connectedAt: status == CallStatus.active ? DateTime.now() : null,
);

// Moves time forward frame by frame so screen changes finish (the call timer never lets pumpAndSettle end).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(registerTestFallbacks);

  testWidgets('user returns several missed calls in a row; the summary stays until OK', (tester) async {
    Responsive.init(Responsive.designSize);
    final updates = StreamController<CallSnapshot>.broadcast();
    final callRepo = callRepositoryWithStream(updates);
    when(() => callRepo.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
    final missedRepo = MockMissedCallRepository();
    when(() => missedRepo.fetch()).thenAnswer(
      (_) async => [
        missed('1', MissedCallType.phone, name: 'Pradeep Bhai', number: '9876543210', minutesAgo: 1),
        missed('2', MissedCallType.phone, number: '9123456780', minutesAgo: 5),
        missed('3', MissedCallType.whatsApp, name: 'Neha', minutesAgo: 3),
      ],
    );
    when(() => missedRepo.clear()).thenAnswer((_) async {});
    when(() => missedRepo.markSeen(any())).thenAnswer((_) async {});
    when(() => missedRepo.openWhatsAppChat(any())).thenAnswer((_) async => WhatsAppOpenResult.chatOpened);
    final navigation = MockNavigationRepository();
    when(() => navigation.events).thenAnswer((_) => const Stream.empty());
    when(() => navigation.moveToBackground()).thenAnswer((_) async {});

    final calls = CallCubit(callRepo);
    final ui = InCallUiCubit(calls);
    final missedCubit = MissedCallsCubit(missedCalls: missedRepo, calls: callRepo, navigation: navigation);
    T stub<T extends Cubit<S>, S>(T cubit, S state) {
      when(() => cubit.state).thenReturn(state);
      return cubit;
    }

    // After each call ends the app reloads the call history.
    final logs = stub(_Logs(), const CallLogsState(status: LoadStatus.ready));
    when(() => logs.isClosed).thenReturn(false);
    when(logs.load).thenAnswer((_) async {});

    final navigatorKey = GlobalKey<NavigatorState>();
    usePhoneScreen(tester);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<NavigationRepository>.value(value: navigation),
          RepositoryProvider<CallRepository>.value(value: callRepo),
          RepositoryProvider<PhoneDataChanges>.value(value: FakePhoneDataChanges()),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<CallCubit>.value(value: calls),
            BlocProvider<InCallUiCubit>.value(value: ui),
            BlocProvider<MissedCallsCubit>.value(value: missedCubit),
            BlocProvider<SetupCubit>.value(
              value: stub(_Setup(), const SetupState(status: SetupStatus(), setupSeen: true)),
            ),
            BlocProvider<CallLogsCubit>.value(value: logs),
            BlocProvider<ContactsCubit>.value(value: stub(_Contacts(), const ContactsState())),
            BlocProvider<BlockedNumbersCubit>.value(value: stub(_Blocked(), BlockedNumbersState())),
            BlocProvider<HomeCubit>.value(value: stub(_Home(), HomeTab.keypad)),
            BlocProvider<DialerCubit>.value(value: stub(_Dialer(), '')),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            navigatorKey: navigatorKey,
            builder: (context, child) => AppShell(navigatorKey: navigatorKey, child: child!),
            home: const Scaffold(body: Text('Home')),
          ),
        ),
      ),
    );

    // Unlock: the summary opens with 3 missed calls.
    await missedCubit.open(fromBackground: true);
    await settle(tester);
    expect(find.byType(MissedCallsScreen), findsOneWidget);
    expect(find.text(AppStrings.missedCallsTotal(3)), findsOneWidget);

    // 1st call back: a real call screen opens on top, then the call ends.
    await tester.tap(find.byTooltip(AppStrings.callBack).first);
    await tester.pump();
    verify(() => callRepo.placeCall('9876543210')).called(1);
    updates.add(CallSnapshot(calls: [liveCall('9876543210', CallStatus.active)]));
    await settle(tester);
    expect(find.byType(OngoingCallScreen), findsOneWidget);
    updates.add(CallSnapshot.empty);
    await settle(tester);

    // Back on the summary: first row ticked, the others still waiting.
    expect(find.byType(OngoingCallScreen), findsNothing);
    expect(find.byType(MissedCallsScreen), findsOneWidget);
    expect(find.text(AppStrings.calledBack), findsOneWidget);
    expect(find.byTooltip(AppStrings.callBack), findsNWidgets(2));

    // 2nd call back straight away, again through a call screen.
    await tester.tap(find.byTooltip(AppStrings.callBack).first);
    await tester.pump();
    verify(() => callRepo.placeCall('9123456780')).called(1);
    updates.add(CallSnapshot(calls: [liveCall('9123456780', CallStatus.dialing)]));
    await settle(tester);
    expect(find.byType(OngoingCallScreen), findsOneWidget);
    updates.add(CallSnapshot.empty);
    await settle(tester);
    expect(find.byType(MissedCallsScreen), findsOneWidget);
    expect(find.text(AppStrings.calledBack), findsNWidgets(2));

    // 3rd: WhatsApp row opens the chat; the summary is still there afterwards.
    await tester.tap(find.byTooltip(AppStrings.callBack));
    await settle(tester);
    verify(() => missedRepo.openWhatsAppChat(any())).called(1);
    expect(find.text(AppStrings.calledBack), findsNWidgets(3));
    verifyNever(() => missedRepo.clear());

    // Only OK clears the list and closes the summary.
    await tester.tap(find.text(AppStrings.ok));
    await settle(tester);
    verify(() => missedRepo.clear()).called(1);
    expect(find.byType(MissedCallsScreen), findsNothing);
    expect(find.text('Home'), findsOneWidget);

    // The history was refreshed when the WhatsApp missed call arrived and after each of the two calls.
    await tester.pump(const Duration(seconds: 2));
    verify(logs.load).called(3);

    // Shut everything down; closing inside the test clock is started here and finished by one more frame.
    await tester.pumpWidget(const SizedBox());
    unawaited(ui.close());
    unawaited(calls.close());
    unawaited(missedCubit.close());
    unawaited(updates.close());
    await tester.pump();
  });
}
