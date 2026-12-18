import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/data/repositories/system_repositories.dart';
import 'package:calloud/features/settings/bloc/settings_cubit.dart';

import '../helpers/test_helpers.dart';

class _Settings extends Mock implements SettingsRepository {}

class _Setup extends Mock implements SetupRepository {}

void main() {
  late _Settings settings;
  late _Setup setup;
  late MockTtsService tts;
  late MockAnnouncementAudioRepository audio;

  setUp(() {
    settings = _Settings();
    setup = _Setup();
    tts = MockTtsService();
    audio = MockAnnouncementAudioRepository();
    when(() => audio.begin(allowWhenSilent: any(named: 'allowWhenSilent'))).thenAnswer((_) async => true);
    when(() => audio.end()).thenAnswer((_) async {});
    when(() => settings.announceCallers).thenReturn(true);
    when(() => settings.announceWhenSilent).thenReturn(false);
    when(() => setup.openSpeechSetup()).thenAnswer((_) async {});
    when(() => tts.speak(any())).thenAnswer((_) async {});
  });

  test('phone with a speech engine: no warning', () async {
    when(() => tts.hasSpeechEngine()).thenAnswer((_) async => true);
    final cubit = SettingsCubit(settings: settings, setup: setup, tts: tts, audio: audio);
    await cubit.checkSpeechEngine();
    expect(cubit.state.speechEngineMissing, isFalse);
    await cubit.close();
  });

  test('phone without a speech engine: warning shown, tapping it opens the fix', () async {
    when(() => tts.hasSpeechEngine()).thenAnswer((_) async => false);
    final cubit = SettingsCubit(settings: settings, setup: setup, tts: tts, audio: audio);
    await cubit.checkSpeechEngine();
    expect(cubit.state.speechEngineMissing, isTrue);

    await cubit.openSpeechSetup();
    verify(() => setup.openSpeechSetup()).called(1);

    // Back from the Play Store with the engine installed: the warning goes away.
    when(() => tts.hasSpeechEngine()).thenAnswer((_) async => true);
    await cubit.checkSpeechEngine();
    expect(cubit.state.speechEngineMissing, isFalse);
    await cubit.close();
  });

  test('test announcement speaks the sample as loud as a real call, then puts the volume back', () async {
    when(() => tts.hasSpeechEngine()).thenAnswer((_) async => true);
    final cubit = SettingsCubit(settings: settings, setup: setup, tts: tts, audio: audio);
    await cubit.playTestAnnouncement();
    verifyInOrder([
      () => audio.begin(allowWhenSilent: true),
      () => tts.speak('Phone call from Test Caller.'),
      () => audio.end(),
    ]);
    await cubit.close();
  });
}
