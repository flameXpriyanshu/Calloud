import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call_details/view/call_details_screen.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';
import 'package:calloud/features/call_logs/view/call_logs_screen.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  late CallLogsCubit logs;
  late BlockedNumbersCubit blocked;
  late FakeBlockRepository blockRepo;
  late MockCallCubit calls;
  late MockPhoneActionsRepository actions;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 0, 30);
  final yesterday = today.subtract(const Duration(days: 1));

  setUp(() async {
    final repo = MockCallLogRepository();
    when(() => repo.fetch()).thenAnswer(
      (_) async => [
        logEntry('1', '9876543210', name: 'Rahul', date: today, duration: const Duration(minutes: 2)),
        logEntry('2', '9000000002', type: CallLogType.missed, date: today),
        logEntry('3', '+91 98765 43210', name: 'Rahul', type: CallLogType.outgoing, date: yesterday),
      ],
    );
    when(() => repo.fetchWhatsApp()).thenAnswer((_) async => const <WhatsAppCallEntry>[]);
    logs = CallLogsCubit(repo);
    await logs.load();
    blockRepo = FakeBlockRepository();
    blocked = BlockedNumbersCubit(blockRepo);
    await blocked.load();
    calls = MockCallCubit();
    when(() => calls.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
    actions = MockPhoneActionsRepository();
    when(() => actions.sendMessage(any())).thenAnswer((_) async => true);
    when(() => actions.openContactCard(any())).thenAnswer((_) async => true);
    when(() => actions.copy(any())).thenAnswer((_) async {});
    when(
      () => actions.openWhatsAppChat(any(), name: any(named: 'name')),
    ).thenAnswer((_) async => WhatsAppOpenResult.chatOpened);
  });

  Widget app() => RepositoryProvider<PhoneActionsRepository>.value(
    value: actions,
    child: MultiBlocProvider(
      providers: [
        BlocProvider<BlockedNumbersCubit>.value(value: blocked),
        BlocProvider<CallLogsCubit>.value(value: logs),
        BlocProvider<CallCubit>.value(value: calls),
        BlocProvider<MissedCallsCubit>.value(value: missedCallsWaiting()),
      ],
      child: wrapScreen(const CallLogsScreen()),
    ),
  );

  Finder chip(String label) => find.widgetWithText(ChoiceChip, label);

  testWidgets('calls are split by day with Today and Yesterday headings', (tester) async {
    await tester.pumpWidget(app());
    expect(find.text(AppStrings.today.toUpperCase()), findsOneWidget);
    expect(find.text(AppStrings.yesterday.toUpperCase()), findsOneWidget);
  });

  testWidgets('the filter chips list only missed, incoming or outgoing calls; All brings everything back', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(find.text(AppStrings.callBack), findsNWidgets(3));

    await tester.tap(chip(AppStrings.callTypeMissed));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.callBack), findsOneWidget);
    expect(find.text('Rahul'), findsNothing);

    await tester.tap(chip(AppStrings.callTypeOutgoing));
    await tester.pumpAndSettle();
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text(AppStrings.callBack), findsOneWidget);

    await tester.tap(chip(AppStrings.filterAll));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.callBack), findsNWidgets(3));
  });

  testWidgets('an empty filter says so and offers All', (tester) async {
    await logs.load();
    logs.emit(
      logs.state.copyWith(
        entries: [logEntry('1', '9876543210', name: 'Rahul', date: today)],
      ),
    );
    await tester.pumpWidget(app());
    await tester.tap(chip(AppStrings.callTypeMissed));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noMissedCallsInHistory), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.filterAll));
    await tester.pumpAndSettle();
    expect(find.text('Rahul'), findsOneWidget);
  });

  testWidgets('tapping a call opens its details: every call with that number and the talk time', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Rahul').first);
    await tester.pumpAndSettle();

    expect(find.byType(CallDetailsScreen), findsOneWidget);
    expect(find.text('Rahul'), findsOneWidget);
    // Both calls with Rahul (written two different ways), not the missed call from someone else.
    expect(find.text(AppStrings.callsSummary(2, '2m 42s')), findsOneWidget);
    expect(find.text('${AppStrings.callTypeIncoming} · 2m 00s'), findsOneWidget);
    expect(find.text('${AppStrings.callTypeOutgoing} · 42s'), findsOneWidget);
    expect(find.text(AppStrings.callTypeMissed), findsNothing);
    // A saved contact offers to open the contact rather than add one.
    expect(find.text(AppStrings.actionOpenContact), findsOneWidget);
  });

  testWidgets('the details buttons call, text, open WhatsApp, copy and open the contact', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.byTooltip(AppStrings.callDetails).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.actionCall));
    await tester.pump();
    verify(() => calls.placeCall('9876543210')).called(1);

    await tester.tap(find.text(AppStrings.actionMessage));
    await tester.pump();
    verify(() => actions.sendMessage('9876543210')).called(1);

    await tester.tap(find.text(AppStrings.actionWhatsApp));
    await tester.pump();
    verify(() => actions.openWhatsAppChat('9876543210', name: 'Rahul')).called(1);

    await tester.tap(find.text(AppStrings.actionCopy));
    await tester.pump();
    verify(() => actions.copy('9876543210')).called(1);
    expect(find.text(AppStrings.numberCopied), findsOneWidget);

    await tester.tap(find.text(AppStrings.actionOpenContact));
    await tester.pump();
    verify(() => actions.openContactCard('9876543210')).called(1);
  });

  testWidgets('an unknown number offers Add contact, and a missing messages app is explained', (tester) async {
    when(() => actions.sendMessage(any())).thenAnswer((_) async => false);
    await tester.pumpWidget(app());
    await tester.tap(find.text('90000 00002'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.actionAddContact), findsOneWidget);
    await tester.tap(find.text(AppStrings.actionMessage));
    await tester.pump();
    expect(find.text(AppStrings.noMessagesApp), findsOneWidget);
  });

  testWidgets('blocking from the details page updates the page and Recents together', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.byTooltip(AppStrings.callDetails).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.block));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(AppStrings.block)));
    await tester.pumpAndSettle();

    expect(blockRepo.items.single.number, '9876543210');
    expect(find.text(AppStrings.blockedBadge), findsOneWidget);
    expect(find.text(AppStrings.unblock), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    // Both of Rahul's cards in Recents now show Blocked.
    expect(find.text(AppStrings.blockedBadge), findsNWidgets(2));
  });

  testWidgets('the details buttons sit in two rows of three and every label fits on one line on a small phone', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.tap(find.byTooltip(AppStrings.callDetails).first);
    await tester.pumpAndSettle();

    const labels = [
      AppStrings.actionCall,
      AppStrings.actionMessage,
      AppStrings.actionWhatsApp,
      AppStrings.actionCopy,
      AppStrings.actionOpenContact,
      AppStrings.block,
    ];
    for (final label in labels) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.didExceedMaxLines, isFalse, reason: '$label is cut off');
    }
    final top = tester.getCenter(find.text(AppStrings.actionCall)).dy;
    expect(tester.getCenter(find.text(AppStrings.actionWhatsApp)).dy, top);
    expect(tester.getCenter(find.text(AppStrings.actionCopy)).dy, greaterThan(top));
    expect(tester.getCenter(find.text(AppStrings.block)).dy, tester.getCenter(find.text(AppStrings.actionCopy)).dy);
    expect(tester.takeException(), isNull);
  });
}
