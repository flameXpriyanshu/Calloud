import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/data/models/missed_call.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  late MockMissedCallRepository missedRepo;
  late MockCallRepository callRepo;
  late MockNavigationRepository navigation;
  late MissedCallsCubit cubit;

  setUpAll(registerTestFallbacks);

  setUp(() {
    missedRepo = MockMissedCallRepository();
    callRepo = MockCallRepository();
    navigation = MockNavigationRepository();
    when(() => missedRepo.fetch()).thenAnswer(
      (_) async => [
        missed('1', MissedCallType.phone, number: '9876543210'),
        missed('2', MissedCallType.phone, number: '9876543210', minutesAgo: 3),
        missed('3', MissedCallType.whatsApp, name: 'Neha'),
      ],
    );
    when(() => missedRepo.clear()).thenAnswer((_) async {});
    when(() => missedRepo.markSeen(any())).thenAnswer((_) async {});
    when(() => missedRepo.openWhatsAppChat(any())).thenAnswer((_) async => WhatsAppOpenResult.chatOpened);
    when(() => callRepo.placeCall(any())).thenAnswer((_) async => PlaceCallResult.success);
    when(() => navigation.moveToBackground()).thenAnswer((_) async {});
    cubit = MissedCallsCubit(missedCalls: missedRepo, calls: callRepo, navigation: navigation);
  });

  tearDown(() => cubit.close());

  test('opens with totals and separate phone / WhatsApp lists', () async {
    await cubit.open();
    expect(cubit.state.visible, isTrue);
    expect(cubit.state.total, 3);
    expect(cubit.state.phoneGroups.single.count, 2);
    expect(cubit.state.whatsAppGroups.single.latest.name, 'Neha');
  });

  test('several call backs in a row keep the summary open', () async {
    await cubit.open();
    expect(await cubit.callBack(cubit.state.phoneGroups.single), CallBackResult.calling);
    verify(() => callRepo.placeCall('9876543210')).called(1);
    expect(await cubit.callBack(cubit.state.whatsAppGroups.single), CallBackResult.whatsAppOpened);
    verify(() => missedRepo.openWhatsAppChat(any())).called(1);
    expect(cubit.state.visible, isTrue);
    expect(cubit.state.calledBackKeys, hasLength(2));
  });

  test('OK clears missed calls and returns to the previous app when opened on unlock', () async {
    await cubit.open(fromBackground: true);
    await cubit.dismissAndClear();
    expect(cubit.state.visible, isFalse);
    verify(() => missedRepo.clear()).called(1);
    verify(() => navigation.moveToBackground()).called(1);
  });

  test('nothing is shown when there are no missed calls', () async {
    when(() => missedRepo.fetch()).thenAnswer((_) async => []);
    await cubit.open();
    expect(cubit.state.visible, isFalse);
  });

  test('opening the summary marks its calls as seen, so unlocking does not open it again for them', () async {
    await cubit.open();
    final seen = verify(() => missedRepo.markSeen(captureAny())).captured.single as List<MissedCall>;
    expect(seen.map((c) => c.id), ['1', '2', '3']);
  });

  test('Back keeps the calls waiting (shown on Recents); OK clears them', () async {
    await cubit.open();
    cubit.hide();
    expect(cubit.state.visible, isFalse);
    expect(cubit.state.waitingCount, 3);
    verifyNever(() => missedRepo.clear());
    await cubit.open();
    await cubit.dismissAndClear();
    expect(cubit.state.waitingCount, 0);
  });

  test('leaving the app closes the summary but keeps the calls', () async {
    await cubit.open(fromBackground: true);
    cubit.onAppHidden();
    expect(cubit.state.visible, isFalse);
    expect(cubit.state.waitingCount, 3);
    verifyNever(() => missedRepo.clear());
  });

  test('the summary stays open while the user is in WhatsApp calling back, and closes after they return', () async {
    await cubit.open();
    await cubit.callBack(cubit.state.whatsAppGroups.single);
    cubit.onAppHidden();
    expect(cubit.state.visible, isTrue);
    cubit
      ..onAppResumed()
      ..onAppHidden();
    expect(cubit.state.visible, isFalse);
  });

  test('refreshWaiting counts the calls without opening the summary', () async {
    await cubit.refreshWaiting();
    expect(cubit.state.visible, isFalse);
    expect(cubit.state.waitingCount, 3);
  });
}
