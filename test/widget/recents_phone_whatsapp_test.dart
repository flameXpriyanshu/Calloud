import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';
import 'package:calloud/features/call_logs/view/call_logs_screen.dart';
import 'package:calloud/features/call_logs/widgets/whatsapp_call_log_tile.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  late MockCallLogRepository repo;
  late CallLogsCubit logs;
  late BlockedNumbersCubit blocked;
  late MockCallCubit calls;
  final asha = waEntry('wa_1', name: 'Asha', number: '+919812345678');

  Future<void> loadWith(List<WhatsAppCallEntry> whatsApp) async {
    when(() => repo.fetchWhatsApp()).thenAnswer((_) async => whatsApp);
    logs = CallLogsCubit(repo);
    await logs.load();
  }

  setUp(() async {
    repo = MockCallLogRepository();
    when(() => repo.fetch()).thenAnswer((_) async => [logEntry('1', '9876543210', name: 'Rahul')]);
    blocked = BlockedNumbersCubit(FakeBlockRepository());
    await blocked.load();
    calls = MockCallCubit();
  });

  Finder chip(String label) => find.widgetWithText(ChoiceChip, label);

  // The chip row scrolls sideways when the chips do not all fit, so bring the chip into view first.
  Future<void> tapChip(WidgetTester tester, String label) async {
    await tester.ensureVisible(chip(label));
    await tester.pumpAndSettle();
    await tester.tap(chip(label));
    await tester.pumpAndSettle();
  }

  Widget app() => MultiBlocProvider(
    providers: [
      BlocProvider<BlockedNumbersCubit>.value(value: blocked),
      BlocProvider<CallLogsCubit>.value(value: logs),
      BlocProvider<CallCubit>.value(value: calls),
      BlocProvider<MissedCallsCubit>.value(value: missedCallsWaiting()),
    ],
    child: wrapScreen(const CallLogsScreen()),
  );

  testWidgets('Phone shows only phone calls; WhatsApp shows only WhatsApp calls', (tester) async {
    await loadWith([asha]);
    await tester.pumpWidget(app());
    expect(find.text(AppStrings.historyPhone), findsOneWidget);
    expect(find.text(AppStrings.historyWhatsApp), findsOneWidget);
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text('Asha'), findsNothing);

    await tester.tap(find.text(AppStrings.historyWhatsApp));
    await tester.pumpAndSettle();
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text(AppStrings.callTypeMissed), findsWidgets);
    expect(find.text('Rahul'), findsNothing);
    // Android cannot block WhatsApp callers, so a WhatsApp row offers only Call Back.
    expect(find.text(AppStrings.block), findsNothing);
    expect(find.text(AppStrings.callBack), findsOneWidget);

    await tester.tap(find.text(AppStrings.historyPhone));
    await tester.pumpAndSettle();
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text('Asha'), findsNothing);
  });

  testWidgets('WhatsApp rows use the same words and icons as phone rows', (tester) async {
    await loadWith([
      waEntry('wa_1', name: 'Asha', outcome: WhatsAppCallOutcome.answered),
      waEntry('wa_2', name: 'Vikram', outcome: WhatsAppCallOutcome.declined),
      waEntry('wa_3', name: 'Neha', outcome: WhatsAppCallOutcome.outgoing),
    ]);
    await tester.pumpWidget(app());
    await tester.tap(find.text(AppStrings.historyWhatsApp));
    await tester.pumpAndSettle();
    final rows = find.byType(WhatsAppCallLogTile);
    Finder inRow(Finder finder) => find.descendant(of: rows, matching: finder);
    expect(inRow(find.text(AppStrings.callTypeIncoming)), findsOneWidget);
    expect(inRow(find.text(AppStrings.callTypeDeclined)), findsOneWidget);
    expect(inRow(find.text(AppStrings.callTypeOutgoing)), findsOneWidget);
    expect(inRow(find.byIcon(Icons.call_received_rounded)), findsOneWidget);
    expect(inRow(find.byIcon(Icons.call_end_rounded)), findsOneWidget);
    expect(inRow(find.byIcon(Icons.call_made_rounded)), findsOneWidget);
  });

  testWidgets('Call Back on a WhatsApp call opens the chat; a missing WhatsApp is explained', (tester) async {
    await loadWith([asha]);
    when(() => repo.openWhatsAppChat(asha)).thenAnswer((_) async => WhatsAppOpenResult.chatOpened);
    await tester.pumpWidget(app());
    await tester.tap(find.text(AppStrings.historyWhatsApp));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.callBack));
    await tester.pump();
    verify(() => repo.openWhatsAppChat(asha)).called(1);
    verifyNever(() => calls.placeCall(any()));
    expect(find.text(AppStrings.whatsAppNotInstalled), findsNothing);

    when(() => repo.openWhatsAppChat(asha)).thenAnswer((_) async => WhatsAppOpenResult.notInstalled);
    await tester.tap(find.text(AppStrings.callBack));
    await tester.pump();
    expect(find.text(AppStrings.whatsAppNotInstalled), findsOneWidget);
  });

  testWidgets('an empty WhatsApp list explains where the calls come from', (tester) async {
    await loadWith(const []);
    await tester.pumpWidget(app());
    await tester.tap(find.text(AppStrings.historyWhatsApp));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noWhatsAppHistory), findsOneWidget);
    expect(find.text(AppStrings.noWhatsAppHistoryHint), findsOneWidget);
  });

  testWidgets('WhatsApp has the same filters as phone calls: All, Missed, Incoming, Outgoing', (tester) async {
    usePhoneScreen(tester);
    await loadWith([
      waEntry('wa_1', name: 'Asha', outcome: WhatsAppCallOutcome.missed),
      waEntry('wa_2', name: 'Vikram', outcome: WhatsAppCallOutcome.answered),
      waEntry('wa_3', name: 'Neha', outcome: WhatsAppCallOutcome.declined),
      waEntry('wa_4', name: 'Kiran', outcome: WhatsAppCallOutcome.outgoing),
    ]);
    await tester.pumpWidget(app());
    await tester.tap(find.text(AppStrings.historyWhatsApp));
    await tester.pumpAndSettle();
    final chipLabels = tester
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .map((chip) => (chip.label as Text).data)
        .toList();
    expect(chipLabels, [
      AppStrings.filterAll,
      AppStrings.callTypeMissed,
      AppStrings.callTypeIncoming,
      AppStrings.callTypeOutgoing,
    ]);
    for (final name in ['Asha', 'Vikram', 'Neha', 'Kiran']) {
      expect(find.text(name), findsOneWidget);
    }

    await tapChip(tester, AppStrings.callTypeMissed);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Vikram'), findsNothing);
    expect(find.text('Neha'), findsNothing);
    expect(find.text('Kiran'), findsNothing);

    // Incoming covers answered and declined calls, like it does for phone calls.
    await tapChip(tester, AppStrings.callTypeIncoming);
    expect(find.text('Vikram'), findsOneWidget);
    expect(find.text('Neha'), findsOneWidget);
    expect(find.text('Asha'), findsNothing);
    expect(find.text('Kiran'), findsNothing);

    await tapChip(tester, AppStrings.callTypeOutgoing);
    expect(find.text('Kiran'), findsOneWidget);
    expect(find.text('Vikram'), findsNothing);

    // The phone list keeps its own choice (still All).
    await tester.tap(find.text(AppStrings.historyPhone));
    await tester.pumpAndSettle();
    expect(find.text('Rahul'), findsOneWidget);
    expect(logs.state.whatsAppFilter, CallLogFilter.outgoing);
    expect(logs.state.filter, CallLogFilter.all);
  });

  testWidgets('a WhatsApp filter with no calls says so and offers All', (tester) async {
    await loadWith([waEntry('wa_1', name: 'Asha', outcome: WhatsAppCallOutcome.answered)]);
    await tester.pumpWidget(app());
    await tester.tap(find.text(AppStrings.historyWhatsApp));
    await tester.pumpAndSettle();
    await tapChip(tester, AppStrings.callTypeMissed);
    expect(find.text(AppStrings.noMissedWhatsAppCalls), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.filterAll).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Asha'), findsOneWidget);
  });
}
