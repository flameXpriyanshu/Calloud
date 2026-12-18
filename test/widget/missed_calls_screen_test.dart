import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/core/theme/app_colors.dart';
import 'package:calloud/core/utils/date_time_utils.dart';
import 'package:calloud/core/widgets/call_source.dart';
import 'package:calloud/data/models/missed_call.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';
import 'package:calloud/features/missed_calls/view/missed_calls_screen.dart';
import 'package:calloud/features/missed_calls/widgets/missed_call_tile.dart';

import '../helpers/test_helpers.dart';

void main() {
  setUpAll(registerTestFallbacks);

  testWidgets('summary lists phone and WhatsApp calls, allows several call backs, OK clears', (tester) async {
    final missedRepo = MockMissedCallRepository();
    final callRepo = MockCallRepository();
    final navigation = MockNavigationRepository();
    when(() => missedRepo.fetch()).thenAnswer(
      (_) async => [
        missed('1', MissedCallType.phone, name: 'Rahul', number: '9876543210'),
        missed('2', MissedCallType.phone, number: '9000000001', minutesAgo: 2),
        missed('3', MissedCallType.whatsApp, name: 'Neha', minutesAgo: 1),
      ],
    );
    when(() => missedRepo.clear()).thenAnswer((_) async {});
    when(() => missedRepo.markSeen(any())).thenAnswer((_) async {});
    when(() => missedRepo.openWhatsAppChat(any())).thenAnswer((_) async => WhatsAppOpenResult.chatOpened);
    when(() => callRepo.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
    final cubit = MissedCallsCubit(missedCalls: missedRepo, calls: callRepo, navigation: navigation);
    await cubit.open();

    usePhoneScreen(tester);
    await tester.pumpWidget(BlocProvider.value(value: cubit, child: wrapScreen(const MissedCallsScreen())));

    expect(find.text(AppStrings.missedCallsTotal(3)), findsOneWidget);
    expect(find.text(AppStrings.phoneCallsSection.toUpperCase()), findsOneWidget);
    expect(find.text(AppStrings.whatsAppCallsSection.toUpperCase()), findsOneWidget);
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text('Neha'), findsOneWidget);
    expect(find.byTooltip(AppStrings.callBack), findsNWidgets(3));

    await tester.tap(find.byTooltip(AppStrings.callBack).first);
    await tester.pump();
    await tester.tap(find.byTooltip(AppStrings.callBack).last);
    await tester.pump();

    verify(() => callRepo.placeCall(any())).called(1);
    verify(() => missedRepo.openWhatsAppChat(any())).called(1);
    expect(find.text(AppStrings.calledBack), findsNWidgets(2));
    expect(cubit.state.visible, isTrue);

    await tester.tap(find.text(AppStrings.ok));
    await tester.pump();
    verify(() => missedRepo.clear()).called(1);
    expect(cubit.state.visible, isFalse);
    await cubit.close();
  });

  testWidgets('a caller who rang several times is one row; ⓘ lists the time of every call', (tester) async {
    final missedRepo = MockMissedCallRepository();
    final callRepo = MockCallRepository();
    when(() => missedRepo.fetch()).thenAnswer(
      (_) async => [
        missed('1', MissedCallType.phone, name: 'Rahul', number: '9876543210'),
        missed('2', MissedCallType.phone, name: 'Rahul', number: '9876543210', minutesAgo: 12),
        missed('3', MissedCallType.phone, name: 'Rahul', number: '9876543210', minutesAgo: 47),
      ],
    );
    when(() => missedRepo.markSeen(any())).thenAnswer((_) async {});
    when(() => callRepo.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
    final cubit = MissedCallsCubit(missedCalls: missedRepo, calls: callRepo, navigation: MockNavigationRepository());
    await cubit.open();

    usePhoneScreen(tester);
    await tester.pumpWidget(BlocProvider.value(value: cubit, child: wrapScreen(const MissedCallsScreen())));

    // The row stays compact: the count and the last time only.
    final calls = cubit.state.phoneGroups.single.calls;
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text(AppStrings.missedCallsTotal(3)), findsWidgets);
    expect(find.text(AppStrings.lastMissedAt(DateTimeUtils.friendlyDate(calls.first.time))), findsOneWidget);
    expect(find.text(DateTimeUtils.friendlyDate(calls.last.time)), findsNothing);

    // ⓘ opens every call's time, newest first, with a Call Back button.
    await tester.tap(find.byTooltip(AppStrings.seeAllMissedCalls));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.missedCallsTotal(3).toUpperCase()), findsOneWidget);
    for (final call in calls) {
      expect(find.text(DateTimeUtils.friendlyDate(call.time)), findsOneWidget);
    }
    expect(find.text('98765 43210'), findsOneWidget);
    expect(find.text(AppStrings.sourcePhoneCall), findsOneWidget);

    await tester.tap(find.text(AppStrings.callBack)); // The sheet's labelled button
    await tester.pumpAndSettle();
    verify(() => callRepo.placeCall('9876543210')).called(1);
    expect(find.text(AppStrings.lastMissedAt(DateTimeUtils.friendlyDate(calls.first.time))), findsOneWidget);
    expect(find.text(AppStrings.calledBack), findsOneWidget);
    await cubit.close();
  });

  testWidgets('every missed call says whether it was a phone call or a WhatsApp call', (tester) async {
    final missedRepo = MockMissedCallRepository();
    when(() => missedRepo.fetch()).thenAnswer(
      (_) async => [
        missed('1', MissedCallType.phone, name: 'Rahul', number: '9876543210'),
        missed('2', MissedCallType.phone, number: '9000000001', minutesAgo: 2),
        missed('3', MissedCallType.whatsApp, name: 'Neha', minutesAgo: 1),
      ],
    );
    when(() => missedRepo.markSeen(any())).thenAnswer((_) async {});
    final cubit = MissedCallsCubit(
      missedCalls: missedRepo,
      calls: MockCallRepository(),
      navigation: MockNavigationRepository(),
    );
    await cubit.open();

    usePhoneScreen(tester);
    await tester.pumpWidget(BlocProvider.value(value: cubit, child: wrapScreen(const MissedCallsScreen())));

    // The header splits the total, and each row carries its own label.
    expect(find.text(AppStrings.sourceCount(2, whatsApp: false)), findsOneWidget);
    expect(find.text(AppStrings.sourceCount(1, whatsApp: true)), findsOneWidget);
    expect(find.text(AppStrings.phoneCallsSection.toUpperCase()), findsOneWidget);
    expect(find.text(AppStrings.whatsAppCallsSection.toUpperCase()), findsOneWidget);
    final badges = tester.widgetList<SourceAvatar>(find.byType(SourceAvatar)).map((a) => a.source).toList();
    expect(badges, [CallSource.phone, CallSource.phone, CallSource.whatsApp]);

    // Phone and WhatsApp rows share one green call button, the same as everywhere else in the app.
    final buttons = tester.widgetList<Material>(
      find.descendant(of: find.byType(CallBackButton), matching: find.byType(Material)),
    );
    expect(buttons, hasLength(3));
    for (final button in buttons) {
      expect(button.color, AppColors.accept);
    }
    await cubit.close();
  });
}
