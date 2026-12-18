import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/core/theme/app_colors.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/contact.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call_details/view/call_details_screen.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';
import 'package:calloud/features/contacts/bloc/contacts_cubit.dart';
import 'package:calloud/features/contacts/view/contacts_screen.dart';

import '../helpers/test_helpers.dart';

void main() {
  late ContactsCubit contacts;
  late CallLogsCubit logs;
  late MockCallCubit calls;

  const asha = Contact(
    id: '1',
    name: 'Asha Verma',
    phones: [
      ContactPhone(number: '9000000001', label: 'Mobile'),
      ContactPhone(number: '9000000011', label: 'Work'),
    ],
    starred: true,
  );
  const amit = Contact(
    id: '2',
    name: 'Amit',
    phones: [ContactPhone(number: '9000000002', label: 'Mobile')],
  );
  const rahul = Contact(
    id: '3',
    name: 'Rahul',
    phones: [ContactPhone(number: '9000000003', label: 'Mobile')],
  );

  setUp(() async {
    final repo = MockContactsRepository();
    when(() => repo.fetch()).thenAnswer((_) async => [amit, asha, rahul]);
    contacts = ContactsCubit(repo);
    await contacts.load();
    final logRepo = MockCallLogRepository();
    when(() => logRepo.fetch()).thenAnswer(
      (_) async => [
        logEntry('1', '9000000011', type: CallLogType.outgoing),
        logEntry('2', '9000000001'),
        logEntry('3', '9000000003'),
      ],
    );
    when(() => logRepo.fetchWhatsApp()).thenAnswer((_) async => const <WhatsAppCallEntry>[]);
    logs = CallLogsCubit(logRepo);
    await logs.load();
    calls = MockCallCubit();
    when(() => calls.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
  });

  Widget app() => RepositoryProvider<PhoneActionsRepository>.value(
    value: MockPhoneActionsRepository(),
    child: MultiBlocProvider(
      providers: [
        BlocProvider<ContactsCubit>.value(value: contacts),
        BlocProvider<CallLogsCubit>.value(value: logs),
        BlocProvider<CallCubit>.value(value: calls),
        BlocProvider<BlockedNumbersCubit>.value(value: BlockedNumbersCubit(FakeBlockRepository())),
      ],
      child: wrapScreen(const ContactsScreen()),
    ),
  );

  // A letter heading (the avatars show initials too, so match the heading's brand colour).
  Finder heading(String letter) =>
      find.byWidgetPredicate((w) => w is Text && w.data == letter && w.style?.color == AppColors.primary);

  testWidgets('starred contacts show as Favourites; everyone is listed under letter headings', (tester) async {
    await tester.pumpWidget(app());
    expect(find.text(AppStrings.favourites.toUpperCase()), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget); // first name in the favourites row
    expect(heading('A'), findsOneWidget);
    expect(heading('R'), findsOneWidget);
    expect(find.text(AppStrings.searchContactsCount(3)), findsOneWidget);
  });

  testWidgets('searching hides the favourites row and the headings', (tester) async {
    await tester.pumpWidget(app());
    await tester.enterText(find.byType(TextField), 'rah');
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.favourites.toUpperCase()), findsNothing);
    expect(heading('R'), findsNothing);
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text('Amit'), findsNothing);
  });

  testWidgets('tapping a favourite with one number calls it', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Rahul'));
    await tester.pump();
    verify(() => calls.placeCall('9000000003')).called(1);
  });

  testWidgets('the info button opens the contact with all numbers and the calls on any of them', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(app());
    await tester.tap(find.byTooltip(AppStrings.contactDetails).at(1)); // Asha is second under "A"
    await tester.pumpAndSettle();

    expect(find.byType(CallDetailsScreen), findsOneWidget);
    expect(find.text('Asha Verma'), findsOneWidget);
    expect(find.text(AppStrings.numbersHeading.toUpperCase()), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text(AppStrings.callsSummary(2, '1m 24s')), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.actionCall).last);
    await tester.pump();
    verify(() => calls.placeCall('9000000011')).called(1);
  });
}
