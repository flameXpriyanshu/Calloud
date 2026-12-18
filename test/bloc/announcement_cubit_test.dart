import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_constants.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/features/call/bloc/call_cubit.dart';
import 'package:calloud/features/incoming_call/bloc/announcement_cubit.dart';

import '../helpers/test_helpers.dart';

void main() {
  late StreamController<CallSnapshot> updates;
  late CallCubit calls;
  late MockTtsService tts;
  late MockAnnouncementAudioRepository audio;
  late MockSettingsRepository settings;

  setUp(() {
    updates = StreamController<CallSnapshot>.broadcast();
    calls = CallCubit(callRepositoryWithStream(updates));
    tts = MockTtsService();
    audio = MockAnnouncementAudioRepository();
    settings = MockSettingsRepository();
    when(() => tts.speak(any())).thenAnswer((_) async {});
    when(() => tts.stop()).thenAnswer((_) async {});
    when(() => audio.begin(allowWhenSilent: any(named: 'allowWhenSilent'))).thenAnswer((_) async => true);
    when(() => audio.end()).thenAnswer((_) async {});
    when(() => settings.announceCallers).thenReturn(true);
    when(() => settings.announceWhenSilent).thenReturn(false);
  });

  tearDown(() async {
    await calls.close();
    await updates.close();
  });

  test('speaks "Phone call from …" twice with a 2 second gap, then restores volume', () async {
    final gaps = <Duration>[];
    final cubit = AnnouncementCubit(
      callCubit: calls,
      tts: tts,
      audio: audio,
      settings: settings,
      delay: (d) async => gaps.add(d),
    );
    updates.add(CallSnapshot(calls: [ringingCall(name: 'Rahul')]));
    await pumpEventQueue();

    verify(() => tts.speak('Phone call from Rahul.')).called(AppConstants.announcementRepeatCount);
    expect(AppConstants.announcementRepeatCount, 2);
    expect(gaps, [const Duration(seconds: 2)]);
    verify(() => audio.end()).called(1);
    expect(cubit.state.isSpeaking, isFalse);
    await cubit.close();
  });

  test('stops after the first announcement when the call is answered', () async {
    final gap = Completer<void>();
    final cubit = AnnouncementCubit(
      callCubit: calls,
      tts: tts,
      audio: audio,
      settings: settings,
      delay: (_) => gap.future,
    );
    updates.add(
      const CallSnapshot(
        whatsAppCall: WhatsAppCall(id: 'w1', name: 'Neha'),
      ),
    );
    await pumpEventQueue();
    verify(() => tts.speak('WhatsApp call from Neha.')).called(1);

    updates.add(CallSnapshot.empty);
    await pumpEventQueue();
    gap.complete();
    await pumpEventQueue();

    verifyNever(() => tts.speak(any()));
    verify(() => audio.end()).called(1);
    expect(cubit.state.activeKey, isNull);
    await cubit.close();
  });

  test('Silence stops the announcement at once; the call keeps ringing', () async {
    final gap = Completer<void>();
    final cubit = AnnouncementCubit(
      callCubit: calls,
      tts: tts,
      audio: audio,
      settings: settings,
      delay: (_) => gap.future,
    );
    final call = ringingCall(name: 'Rahul');
    updates.add(CallSnapshot(calls: [call]));
    await pumpEventQueue();
    verify(() => tts.speak('Phone call from Rahul.')).called(1);

    updates.add(
      CallSnapshot(
        calls: [
          PhoneCall(
            id: call.id,
            number: call.number,
            name: call.name,
            nameSource: call.nameSource,
            status: call.status,
            isIncoming: true,
            isSilenced: true,
          ),
        ],
      ),
    );
    await pumpEventQueue();
    gap.complete();
    await pumpEventQueue();

    verifyNever(() => tts.speak(any()));
    verify(() => audio.end()).called(1);
    expect(cubit.state.activeKey, isNull);
    await cubit.close();
  });

  test('stays quiet when announcements are switched off', () async {
    when(() => settings.announceCallers).thenReturn(false);
    final cubit = AnnouncementCubit(callCubit: calls, tts: tts, audio: audio, settings: settings, delay: (_) async {});
    updates.add(CallSnapshot(calls: [ringingCall()]));
    await pumpEventQueue();
    verifyNever(() => tts.speak(any()));
    verifyNever(() => audio.begin(allowWhenSilent: any(named: 'allowWhenSilent')));
    await cubit.close();
  });
}
