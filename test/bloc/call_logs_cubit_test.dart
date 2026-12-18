import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/utils/load_status.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/features/call_logs/bloc/call_logs_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  late MockCallLogRepository repo;
  final entries = [logEntry('1', '9876543210', name: 'Rahul')];
  final whatsApp = [waEntry('wa_1', name: 'Asha')];

  setUp(() {
    repo = MockCallLogRepository();
    when(() => repo.fetchWhatsApp()).thenAnswer((_) async => const <WhatsAppCallEntry>[]);
  });

  blocTest<CallLogsCubit, CallLogsState>(
    'loads the call history',
    build: () {
      when(() => repo.fetch()).thenAnswer((_) async => entries);
      return CallLogsCubit(repo);
    },
    act: (cubit) => cubit.load(),
    expect: () => [
      const CallLogsState(status: LoadStatus.loading),
      CallLogsState(status: LoadStatus.ready, entries: entries),
    ],
  );

  blocTest<CallLogsCubit, CallLogsState>(
    'keeps old entries when a reload fails',
    build: () {
      when(() => repo.fetch()).thenThrow(Exception('boom'));
      return CallLogsCubit(repo);
    },
    seed: () => CallLogsState(status: LoadStatus.ready, entries: entries),
    act: (cubit) => cubit.load(),
    expect: () => [CallLogsState(status: LoadStatus.failure, entries: entries)],
  );

  blocTest<CallLogsCubit, CallLogsState>(
    'loads phone calls and WhatsApp calls into separate lists',
    build: () {
      when(() => repo.fetch()).thenAnswer((_) async => entries);
      when(() => repo.fetchWhatsApp()).thenAnswer((_) async => whatsApp);
      return CallLogsCubit(repo);
    },
    act: (cubit) => cubit.load(),
    skip: 1,
    expect: () => [CallLogsState(status: LoadStatus.ready, entries: entries, whatsAppEntries: whatsApp)],
  );

  blocTest<CallLogsCubit, CallLogsState>(
    'a WhatsApp list problem never hides the phone calls',
    build: () {
      when(() => repo.fetch()).thenAnswer((_) async => entries);
      when(() => repo.fetchWhatsApp()).thenThrow(Exception('boom'));
      return CallLogsCubit(repo);
    },
    seed: () => CallLogsState(whatsAppEntries: whatsApp),
    act: (cubit) => cubit.load(),
    skip: 1,
    expect: () => [CallLogsState(status: LoadStatus.ready, entries: entries, whatsAppEntries: whatsApp)],
  );

  blocTest<CallLogsCubit, CallLogsState>(
    'the switch changes which list is shown and keeps both lists',
    build: () => CallLogsCubit(repo),
    seed: () => CallLogsState(status: LoadStatus.ready, entries: entries, whatsAppEntries: whatsApp),
    act: (cubit) => cubit
      ..showSource(CallHistorySource.whatsApp)
      ..showSource(CallHistorySource.whatsApp)
      ..showSource(CallHistorySource.phone),
    expect: () => [
      CallLogsState(
        status: LoadStatus.ready,
        entries: entries,
        whatsAppEntries: whatsApp,
        source: CallHistorySource.whatsApp,
      ),
      CallLogsState(status: LoadStatus.ready, entries: entries, whatsAppEntries: whatsApp),
    ],
  );

  test('Call Back on a WhatsApp entry opens that chat', () async {
    when(() => repo.openWhatsAppChat(whatsApp.first)).thenAnswer((_) async => WhatsAppOpenResult.chatOpened);
    final cubit = CallLogsCubit(repo);
    expect(await cubit.openWhatsAppChat(whatsApp.first), WhatsAppOpenResult.chatOpened);
    verify(() => repo.openWhatsAppChat(whatsApp.first)).called(1);
    await cubit.close();
  });

  blocTest<CallLogsCubit, CallLogsState>(
    'the filter changes which phone calls are listed and keeps the full history',
    build: () => CallLogsCubit(repo),
    seed: () => CallLogsState(
      status: LoadStatus.ready,
      entries: [
        logEntry('1', '9000000001'),
        logEntry('2', '9000000002', type: CallLogType.missed),
      ],
    ),
    act: (cubit) => cubit
      ..showFilter(CallLogFilter.missed)
      ..showFilter(CallLogFilter.missed),
    verify: (cubit) {
      expect(cubit.state.entries, hasLength(2));
      expect(cubit.state.visibleEntries.map((e) => e.id), ['2']);
    },
    expect: () => [isA<CallLogsState>().having((s) => s.filter, 'filter', CallLogFilter.missed)],
  );
}
