import 'package:flutter_tts/flutter_tts.dart';

import '../constants/app_constants.dart';
import 'tts_voice_picker.dart';

/// Speaks through the phone's default TTS engine (never picks another engine), so it works on any Android phone:
/// Indian English when the phone has it, otherwise another English accent, otherwise the engine's own language.
class TtsService {
  TtsService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  // The one-time setup; shared so it never runs twice at the same time.
  Future<void>? _setup;

  // True when the engine was missing or stopped working, so the next setup reconnects to the phone's default engine.
  bool _reconnect = false;

  // True when speech was cut off on purpose (call answered), so that is not mistaken for a broken engine.
  bool _stopRequested = false;

  /// Gets the voice ready in advance so the first announcement starts without delay.
  Future<void> warmUp() => _prepare();

  /// True when the phone has at least one text-to-speech engine (false means nothing can be spoken).
  Future<bool> hasSpeechEngine() async {
    try {
      final engines = await _tts.getEngines;
      return engines is List && engines.isNotEmpty;
    } catch (_) {
      // Could not ask the phone; assume it is fine rather than show a false warning.
      return true;
    }
  }

  /// Speaks the text and waits until it has been said (or the time limit passes).
  Future<void> speak(String text) async {
    try {
      await _prepare();
      _stopRequested = false;
      final result = await _tts
          .speak(text)
          .then<Object?>((r) => r)
          .timeout(AppConstants.speechTimeout, onTimeout: () => null);
      // The engine refused (for example it was updated or crashed): reconnect before the next sentence.
      if (result == 0 && !_stopRequested) _resetEngine();
    } catch (_) {
      // A missing TTS engine must never break the call screen; reconnect next time.
      _resetEngine();
    }
  }

  /// Stops speaking immediately.
  Future<void> stop() async {
    _stopRequested = true;
    try {
      await _tts.stop();
    } catch (_) {
      // Nothing was speaking.
    }
  }

  Future<void> _prepare() => _setup ??= _runSetup();

  void _resetEngine() {
    _setup = null;
    _reconnect = true;
  }

  // Full volume, natural speed, the clearest English voice, and wait for each sentence to finish.
  Future<void> _runSetup() async {
    try {
      if (!await hasSpeechEngine()) {
        // No engine on this phone yet: check again next time (the user may install one from Settings).
        _resetEngine();
        return;
      }
      if (_reconnect) {
        // Connect again to whatever engine the phone uses by default (never a different one).
        final defaultEngine = await _tts.getDefaultEngine;
        if (defaultEngine is String && defaultEngine.isNotEmpty) await _tts.setEngine(defaultEngine);
        _reconnect = false;
      }
      await _tts.awaitSpeakCompletion(true);
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(AppConstants.speechRate);
      await _tts.setPitch(1.0);
      await _chooseVoice();
    } catch (_) {
      // Try the setup again next time.
      _resetEngine();
    }
  }

  // Tries Indian English first, then the other English accents; if none exist the engine's default language stays.
  Future<void> _chooseVoice() async {
    for (final locale in AppConstants.speechLocales) {
      try {
        if (await _tts.setLanguage(locale) != 1) continue;
        final voice = TtsVoicePicker.pick(await _tts.getVoices, locale);
        if (voice != null) await _tts.setVoice(voice);
        return;
      } catch (_) {
        // Try the next accent.
      }
    }
  }
}
