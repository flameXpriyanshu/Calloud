import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/features/blocking/bloc/blocked_numbers_cubit.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';
import 'package:calloud/features/call_logs/view/call_logs_screen.dart';
import 'package:calloud/features/settings/view/blocked_numbers_screen.dart';

import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  late FakeBlockRepository blockRepo;
  late BlockedNumbersCubit blocked;
  late CallLogsCubit logs;
  late MockCallCubit calls;

  setUp(() async {
    blockRepo = FakeBlockRepository();
    blocked = BlockedNumbersCubit(blockRepo);
    await blocked.load();
    final logRepo = MockCallLogRepository();
    when(() => logRepo.fetch()).thenAnswer((_) async => [logEntry('1', '9876543210', name: 'Rahul')]);
    logs = CallLogsCubit(logRepo);
    await logs.load();
    calls = MockCallCubit();
    when(() => calls.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
  });

  Widget app(Widget screen) => MultiBlocProvider(
    providers: [
      BlocProvider<BlockedNumbersCubit>.value(value: blocked),
      BlocProvider<CallLogsCubit>.value(value: logs),
      BlocProvider<CallCubit>.value(value: calls),
      BlocProvider<MissedCallsCubit>.value(value: missedCallsWaiting()),
    ],
    child: wrapScreen(screen),
  );

  Finder dialogButton(String label) => find.descendant(of: find.byType(AlertDialog), matching: find.text(label));

  testWidgets('every call log entry has Call Back and Block buttons; Call Back places a call', (tester) async {
    await tester.pumpWidget(app(const CallLogsScreen()));
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text(AppStrings.callBack), findsOneWidget);
    expect(find.text(AppStrings.block), findsOneWidget);

    await tester.tap(find.text(AppStrings.callBack));
    await tester.pump();
    verify(() => calls.placeCall('9876543210')).called(1);
  });

  testWidgets('Block asks first; Cancel changes nothing', (tester) async {
    await tester.pumpWidget(app(const CallLogsScreen()));
    await tester.tap(find.text(AppStrings.block));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.blockDialogTitle), findsOneWidget);

    await tester.tap(dialogButton(AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(blockRepo.items, isEmpty);
    expect(find.text(AppStrings.blockedBadge), findsNothing);
  });

  testWidgets('blocking shows the Blocked badge and Unblock button, unblocking removes them', (tester) async {
    await tester.pumpWidget(app(const CallLogsScreen()));

    await tester.tap(find.text(AppStrings.block));
    await tester.pumpAndSettle();
    await tester.tap(dialogButton(AppStrings.block));
    await tester.pumpAndSettle();

    expect(blockRepo.items.single.number, '9876543210');
    expect(find.text(AppStrings.blockedBadge), findsOneWidget);
    expect(find.text(AppStrings.unblock), findsOneWidget);
    expect(find.text(AppStrings.blockedMessage('Rahul')), findsOneWidget);

    await tester.tap(find.text(AppStrings.unblock));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.unblockDialogTitle), findsOneWidget);
    await tester.tap(dialogButton(AppStrings.unblock));
    await tester.pumpAndSettle();

    expect(blockRepo.items, isEmpty);
    expect(find.text(AppStrings.blockedBadge), findsNothing);
    expect(find.text(AppStrings.block), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Settings list shows blocked numbers and Unblock updates it immediately', (tester) async {
    await blocked.block('9000000001');
    await tester.pumpWidget(app(const BlockedNumbersScreen()));
    expect(find.text('90000 00001'), findsOneWidget);

    await tester.tap(find.text(AppStrings.unblock));
    await tester.pumpAndSettle();
    await tester.tap(dialogButton(AppStrings.unblock));
    await tester.pumpAndSettle();

    expect(blockRepo.items, isEmpty);
    expect(find.text(AppStrings.noBlockedNumbers), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a number blocked in Settings shows as Blocked in Recents', (tester) async {
    await blocked.block('+91 98765 43210');
    await tester.pumpWidget(app(const CallLogsScreen()));
    expect(find.text(AppStrings.blockedBadge), findsOneWidget);
    expect(find.text(AppStrings.unblock), findsOneWidget);
  });
}
