import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/core/utils/date_time_utils.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/features/call_details/widgets/call_history_card.dart';
import 'package:calloud/features/call_logs/widgets/call_log_tile.dart';

import '../helpers/test_helpers.dart';

void main() {
  test('the SIM reads "SIM 1 · Jio", or just "SIM 2" when the carrier is unknown or repeats it', () {
    expect(AppStrings.simLabel(1, 'Jio'), 'SIM 1 · Jio');
    expect(AppStrings.simLabel(2, null), 'SIM 2');
    expect(AppStrings.simLabel(2, 'sim 2'), 'SIM 2');
  });

  test('the day reads Today, Yesterday, a date, or a date with the year', () {
    final now = DateTime(2026, 12, 16, 15);
    expect(DateTimeUtils.dayLabel(DateTime(2026, 12, 16, 9), now: now), 'Today');
    expect(DateTimeUtils.dayLabel(DateTime(2026, 12, 15, 23), now: now), 'Yesterday');
    expect(DateTimeUtils.dayLabel(DateTime(2026, 3, 12, 9), now: now), '12 Mar');
    expect(DateTimeUtils.dayLabel(DateTime(2025, 3, 12, 9), now: now), '12 Mar 2025');
  });

  testWidgets('each call shows its type, the number used, the SIM and the time', (tester) async {
    usePhoneScreen(tester);
    final date = DateTime(2026, 3, 12, 10, 42);
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: CallHistoryCard(
            calls: [
              logEntry(
                '1',
                '9876543210',
                type: CallLogType.outgoing,
                date: date,
                duration: const Duration(minutes: 2, seconds: 5),
                simSlot: 2,
                simName: 'Jio',
              ),
              logEntry('2', '9000000001', type: CallLogType.missed, date: date),
            ],
          ),
        ),
      ),
    );

    expect(find.textContaining('Outgoing'), findsOneWidget);
    expect(find.text('SIM 2 · Jio'), findsOneWidget);
    expect(find.byIcon(Icons.sim_card_outlined), findsOneWidget);
    expect(find.text(DateTimeUtils.time(date)), findsNWidgets(2));
    expect(find.text('12 Mar'), findsNWidgets(2));
    expect(find.textContaining('98765'), findsOneWidget);
    expect(find.textContaining('90000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Recents card shows the SIM under the time, and none when Android did not record it', (tester) async {
    usePhoneScreen(tester);
    final date = DateTime(2026, 3, 12, 10, 42);
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: Column(
            children: [
              CallLogTile(
                entry: logEntry(
                  '1',
                  '9876543210',
                  name: 'Kiran',
                  type: CallLogType.outgoing,
                  date: date,
                  simSlot: 1,
                  simName: 'Vi India',
                ),
                isBlocked: false,
                onCallBack: () {},
                onBlockToggle: () {},
                onOpenDetails: () {},
              ),
              CallLogTile(
                entry: logEntry('2', '9000000001', name: 'Asha', date: date),
                isBlocked: false,
                onCallBack: () {},
                onBlockToggle: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('SIM 1 · Vi India'), findsOneWidget);
    expect(find.byIcon(Icons.sim_card_outlined), findsOneWidget);
    final time = tester.getRect(find.text(DateTimeUtils.time(date)).first);
    final sim = tester.getRect(find.text('SIM 1 · Vi India'));
    expect(sim.top, greaterThan(time.bottom));
    expect((sim.right - time.right).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });
}
