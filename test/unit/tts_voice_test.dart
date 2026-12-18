import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/constants/app_constants.dart';
import 'package:calloud/core/services/tts_service.dart';
import 'package:calloud/core/services/tts_voice_picker.dart';

class MockFlutterTts extends Mock implements FlutterTts {}

// Shaped like the voice list flutter_tts returns on Android (Google TTS).
final voices = [
  {'name': 'en-us-x-sfg-local', 'locale': 'en-US', 'quality': 'very high', 'network_required': '0', 'features': ''},
  {'name': 'en-in-x-ene-network', 'locale': 'en-IN', 'quality': 'very high', 'network_required': '1', 'features': ''},
  {
    'name': 'en-in-x-ahp-local',
    'locale': 'en-IN',
    'quality': 'high',
    'network_required': '0',
    'features': 'notInstalled',
  },
  {'name': 'en-in-x-ena-local', 'locale': 'en-IN', 'quality': 'very high', 'network_required': '0', 'features': ''},
];

void main() {
  group('TtsVoicePicker', () {
    test('prefers an installed on-device Indian English voice', () {
      expect(TtsVoicePicker.pick(voices, 'en-IN'), {'name': 'en-in-x-ena-local', 'locale': 'en-IN'});
    });

    test('falls back to an online Indian voice when no on-device one is installed', () {
      expect(TtsVoicePicker.pick(voices.take(3).toList(), 'en-IN')?['name'], 'en-in-x-ene-network');
    });

    test('returns null when the phone has no Indian voice, so the default voice is kept', () {
      expect(TtsVoicePicker.pick(voices.take(1).toList(), 'en-IN'), isNull);
      expect(TtsVoicePicker.pick(null, 'en-IN'), isNull);
    });
  });

  // A pretend TTS plugin on a phone with Google's engine; tests change single answers to imitate other phones.
  MockFlutterTts phoneTts() {
    final tts = MockFlutterTts();
    when(() => tts.getEngines).thenAnswer((_) async => ['com.google.android.tts']);
    when(() => tts.getDefaultEngine).thenAnswer((_) async => 'com.google.android.tts');
    when(() => tts.setEngine(any())).thenAnswer((_) async => 1);
    when(() => tts.awaitSpeakCompletion(any())).thenAnswer((_) async => 1);
    when(() => tts.setVolume(any())).thenAnswer((_) async => 1);
    when(() => tts.setSpeechRate(any())).thenAnswer((_) async => 1);
    when(() => tts.setPitch(any())).thenAnswer((_) async => 1);
    when(() => tts.setLanguage(any())).thenAnswer((_) async => 1);
    when(() => tts.getVoices).thenAnswer((_) async => voices);
    when(() => tts.setVoice(any())).thenAnswer((_) async => 1);
    when(() => tts.speak(any())).thenAnswer((_) async => 1);
    when(() => tts.stop()).thenAnswer((_) async => 1);
    return tts;
  }

  test('TtsService sets Indian English, normal speed and full volume once, then speaks', () async {
    final tts = MockFlutterTts();
    when(() => tts.getEngines).thenAnswer((_) async => ['com.google.android.tts']);
    when(() => tts.awaitSpeakCompletion(any())).thenAnswer((_) async => 1);
    when(() => tts.setVolume(any())).thenAnswer((_) async => 1);
    when(() => tts.setSpeechRate(any())).thenAnswer((_) async => 1);
    when(() => tts.setPitch(any())).thenAnswer((_) async => 1);
    when(() => tts.setLanguage(any())).thenAnswer((_) async => 1);
    when(() => tts.getVoices).thenAnswer((_) async => voices);
    when(() => tts.setVoice(any())).thenAnswer((_) async => 1);
    when(() => tts.speak(any())).thenAnswer((_) async => 1);

    final service = TtsService(tts: tts);
    await Future.wait([service.warmUp(), service.speak('Phone call from Pradeep Bhai.')]);
    await service.speak('again');

    verify(() => tts.setLanguage('en-IN')).called(1);
    verify(() => tts.setVoice({'name': 'en-in-x-ena-local', 'locale': 'en-IN'})).called(1);
    verify(() => tts.setSpeechRate(AppConstants.speechRate)).called(1);
    verify(() => tts.setVolume(1.0)).called(1);
    verify(() => tts.speak('Phone call from Pradeep Bhai.')).called(1);
  });

  test('phone without Indian English: falls back to UK English and still speaks, on the default engine', () async {
    final tts = phoneTts();
    when(() => tts.setLanguage('en-IN')).thenAnswer((_) async => 0);
    when(() => tts.getVoices).thenAnswer(
      (_) async => [
        {'name': 'en-gb-x-gba-local', 'locale': 'en-GB', 'quality': 'high', 'network_required': '0', 'features': ''},
      ],
    );

    await TtsService(tts: tts).speak('Phone call from Asha.');

    verify(() => tts.setLanguage('en-GB')).called(1);
    verifyNever(() => tts.setLanguage('en-US'));
    verify(() => tts.setVoice({'name': 'en-gb-x-gba-local', 'locale': 'en-GB'})).called(1);
    verify(() => tts.speak('Phone call from Asha.')).called(1);
    verifyNever(() => tts.setEngine(any()));
  });

  test('phone with no English voice at all keeps the engine language and still speaks', () async {
    final tts = phoneTts();
    when(() => tts.setLanguage(any())).thenAnswer((_) async => 0);

    await TtsService(tts: tts).speak('Phone call from Asha.');

    verifyNever(() => tts.setVoice(any()));
    verify(() => tts.speak('Phone call from Asha.')).called(1);
  });

  test('phone with no speech engine is reported, and the engine is connected once it is installed', () async {
    final tts = phoneTts();
    when(() => tts.getEngines).thenAnswer((_) async => []);
    final service = TtsService(tts: tts);

    expect(await service.hasSpeechEngine(), isFalse);
    await service.speak('one');
    verifyNever(() => tts.setLanguage(any()));

    // The user installs Google's engine from the Settings warning.
    when(() => tts.getEngines).thenAnswer((_) async => ['com.google.android.tts']);
    expect(await service.hasSpeechEngine(), isTrue);
    await service.speak('two');
    verify(() => tts.setEngine('com.google.android.tts')).called(1);
    verify(() => tts.setLanguage('en-IN')).called(1);
  });

  test('a failed sentence reconnects the default engine; stopping on purpose does not', () async {
    final tts = phoneTts();
    final service = TtsService(tts: tts);

    // Stopped because the call was answered: plugin reports 0, but that is not a failure.
    when(() => tts.speak('stopped')).thenAnswer((_) async {
      await service.stop();
      return 0;
    });
    await service.speak('stopped');
    await service.speak('next');
    verifyNever(() => tts.setEngine(any()));

    // The engine really failed: the next sentence reconnects to the phone's default engine first.
    when(() => tts.speak('broken')).thenAnswer((_) async => 0);
    await service.speak('broken');
    await service.speak('after');
    verify(() => tts.setEngine('com.google.android.tts')).called(1);
    verify(() => tts.speak('after')).called(1);
  });
}
