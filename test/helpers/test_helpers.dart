import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/responsive/responsive.dart';
import 'package:calloud/core/services/tts_service.dart';
import 'package:calloud/core/theme/app_theme.dart';
import 'package:calloud/data/models/blocked_number.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/data/models/missed_call.dart';
import 'package:calloud/data/models/whatsapp_call_entry.dart';
import 'package:calloud/data/repositories/call_repository.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/call/bloc/call_state.dart';
import 'package:calloud/features/missed_calls/bloc/missed_calls_cubit.dart';

// Pretend versions of the real classes so tests never touch Android.
class MockCallRepository extends Mock implements CallRepository {}

class MockCallLogRepository extends Mock implements CallLogRepository {}

class MockBlockRepository extends Mock implements BlockRepository {}

class MockMissedCallRepository extends Mock implements MissedCallRepository {}

class MockNavigationRepository extends Mock implements NavigationRepository {}

class MockPhoneActionsRepository extends Mock implements PhoneActionsRepository {}

class MockContactsRepository extends Mock implements ContactsRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockAnnouncementAudioRepository extends Mock implements AnnouncementAudioRepository {}

class MockTtsService extends Mock implements TtsService {}

class MockCallCubit extends MockCubit<CallState> implements CallCubit {}

class MockMissedCallsCubit extends MockCubit<MissedCallsState> implements MissedCallsCubit {}

/// Lets a test say "the call history changed" the way Android does.
class FakePhoneDataChanges implements PhoneDataChanges {
  final StreamController<PhoneDataChange> controller = StreamController<PhoneDataChange>.broadcast();
  int watchCount = 0;

  @override
  Stream<PhoneDataChange> get changes => controller.stream;

  @override
  Future<void> watch() async => watchCount++;
}

/// A missed-call cubit that only reports how many missed calls are waiting (for screens that show the count).
MockMissedCallsCubit missedCallsWaiting([int count = 0]) {
  final cubit = MockMissedCallsCubit();
  when(() => cubit.state).thenReturn(MissedCallsState(waitingCount: count));
  when(() => cubit.open(fromBackground: any(named: 'fromBackground'))).thenAnswer((_) async {});
  return cubit;
}

/// An in-memory block list that behaves like Android's real one.
class FakeBlockRepository implements BlockRepository {
  final List<BlockedNumber> items = [];
  int _nextId = 1;

  @override
  Future<List<BlockedNumber>> fetch() async => List.of(items);

  @override
  Future<bool> block(String number) async {
    items.add(BlockedNumber(id: '${_nextId++}', number: number));
    return true;
  }

  @override
  Future<bool> unblock(String number) async {
    items.removeWhere((i) => i.number == number);
    return true;
  }
}

/// A call repository whose live updates the test can push by hand.
MockCallRepository callRepositoryWithStream(StreamController<CallSnapshot> controller) {
  final repo = MockCallRepository();
  when(() => repo.snapshots).thenAnswer((_) => controller.stream);
  when(() => repo.current()).thenAnswer((_) async => CallSnapshot.empty);
  return repo;
}

/// A ringing phone call for tests.
PhoneCall ringingCall({String id = 'call_1', String number = '9876543210', String? name}) => PhoneCall(
  id: id,
  number: number,
  name: name,
  nameSource: name == null ? NameSource.unknown : NameSource.contact,
  status: CallStatus.ringing,
  isIncoming: true,
);

/// A missed call for tests.
MissedCall missed(String id, MissedCallType type, {String? name, String? number, int minutesAgo = 0}) => MissedCall(
  id: id,
  type: type,
  name: name,
  number: number,
  time: DateTime(2026, 12, 15, 10).subtract(Duration(minutes: minutesAgo)),
);

/// A call history row for tests.
CallLogEntry logEntry(
  String id,
  String number, {
  String? name,
  CallLogType type = CallLogType.incoming,
  DateTime? date,
  Duration duration = const Duration(seconds: 42),
  int? simSlot,
  String? simName,
}) => CallLogEntry(
  id: id,
  number: number,
  name: name,
  type: type,
  date: date ?? DateTime(2026, 12, 15, 9),
  duration: duration,
  isPrivate: false,
  simSlot: simSlot,
  simName: simName,
);

/// A WhatsApp call history row for tests.
WhatsAppCallEntry waEntry(
  String id, {
  String? name,
  String? number,
  WhatsAppCallOutcome outcome = WhatsAppCallOutcome.missed,
}) => WhatsAppCallEntry(
  id: id,
  name: name,
  number: number,
  packageName: 'com.whatsapp',
  outcome: outcome,
  time: DateTime(2026, 12, 15, 9, 30),
);

/// Wraps a screen in the app theme at the design screen size.
Widget wrapScreen(Widget child) {
  Responsive.init(Responsive.designSize);
  return MaterialApp(theme: AppTheme.light(), home: child);
}

/// Registers sample values mocktail needs for `any()` on our own types.
void registerTestFallbacks() {
  registerFallbackValue(missed('fallback', MissedCallType.phone));
  registerFallbackValue(<MissedCall>[]);
  registerFallbackValue(const Duration(seconds: 1));
}

/// A tall phone-width screen, so every card in a long list is built and can be tapped.
void usePhoneScreen(WidgetTester tester, {double height = 1600}) {
  tester.view
    ..physicalSize = Size(390, height)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
