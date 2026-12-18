import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/app/app_shell.dart';
import 'package:calloud/core/constants/app_constants.dart';
import 'package:calloud/core/responsive/responsive.dart';
import 'package:calloud/core/theme/app_theme.dart';
import 'package:calloud/core/utils/load_status.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/data/models/setup_status.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/in_call_ui_cubit.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';
import 'package:calloud/features/contacts/bloc/contacts_cubit.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';
import 'package:calloud/features/setup/bloc/setup_cubit.dart';

import '../helpers/test_helpers.dart';

class _Setup extends MockCubit<SetupState> implements SetupCubit {}

class _Logs extends MockCubit<CallLogsState> implements CallLogsCubit {}

class _Contacts extends MockCubit<ContactsState> implements ContactsCubit {}

class _Blocked extends MockCubit<BlockedNumbersState> implements BlockedNumbersCubit {}

void main() {
  late FakePhoneDataChanges changes;
  late _Logs logs;
  late _Contacts contacts;
  late _Blocked blocked;
  late MockMissedCallsCubit missed;

  Future<void> pumpShell(WidgetTester tester) async {
    Responsive.init(Responsive.designSize);
    changes = FakePhoneDataChanges();
    final navigation = MockNavigationRepository();
    when(() => navigation.events).thenAnswer((_) => const Stream.empty());
    final calls = CallCubit(callRepositoryWithStream(StreamController<CallSnapshot>.broadcast()));
    logs = _Logs();
    when(() => logs.state).thenReturn(const CallLogsState(status: LoadStatus.ready));
    when(logs.load).thenAnswer((_) async {});
    contacts = _Contacts();
    when(() => contacts.state).thenReturn(const ContactsState());
    when(contacts.load).thenAnswer((_) async {});
    blocked = _Blocked();
    when(() => blocked.state).thenReturn(BlockedNumbersState());
    when(blocked.load).thenAnswer((_) async {});
    missed = missedCallsWaiting();
    when(missed.refreshWaiting).thenAnswer((_) async {});
    final setup = _Setup();
    // Everything granted, as on a phone that finished setup.
    when(() => setup.state).thenReturn(
      const SetupState(
        status: SetupStatus(
          isDefaultDialer: true,
          phonePermission: true,
          callLogPermission: true,
          contactsPermission: true,
          notificationPermission: true,
        ),
        setupSeen: true,
      ),
    );

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<NavigationRepository>.value(value: navigation),
          RepositoryProvider<PhoneDataChanges>.value(value: changes),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<CallCubit>.value(value: calls),
            BlocProvider<InCallUiCubit>.value(value: InCallUiCubit(calls)),
            BlocProvider<MissedCallsCubit>.value(value: missed),
            BlocProvider<SetupCubit>.value(value: setup),
            BlocProvider<CallLogsCubit>.value(value: logs),
            BlocProvider<ContactsCubit>.value(value: contacts),
            BlocProvider<BlockedNumbersCubit>.value(value: blocked),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            navigatorKey: navigatorKey,
            builder: (context, child) => AppShell(navigatorKey: navigatorKey, child: child!),
            home: const Scaffold(body: Text('Recents')),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a call just written to the history shows in Recents at once, without pulling to refresh', (
    tester,
  ) async {
    await pumpShell(tester);

    // Android wrote the finished call (it reports a few changes in a row).
    changes.controller
      ..add(PhoneDataChange.callLog)
      ..add(PhoneDataChange.callLog)
      ..add(PhoneDataChange.callLog);
    await tester.pump(AppConstants.dataChangeSettle);
    await tester.pump();

    // One reload for the whole burst, and the missed-call count is refreshed too.
    verify(logs.load).called(1);
    verify(missed.refreshWaiting).called(1);
  });

  testWidgets('a new WhatsApp call, a saved contact and a block-list change each reload their lists', (tester) async {
    await pumpShell(tester);

    changes.controller.add(PhoneDataChange.whatsAppCalls);
    await tester.pump(AppConstants.dataChangeSettle);
    verify(logs.load).called(1);

    // A contact was saved: contacts reload, and Recents too (it shows contact names).
    changes.controller.add(PhoneDataChange.contacts);
    await tester.pump(AppConstants.contactsChangeSettle);
    verify(contacts.load).called(1);
    verify(logs.load).called(1);

    changes.controller.add(PhoneDataChange.blocked);
    await tester.pump(AppConstants.dataChangeSettle);
    verify(blocked.load).called(1);
  });
}
