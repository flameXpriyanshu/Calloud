import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/tts_service.dart';
import '../../../data/repositories/system_repositories.dart';

/// The announcement switches shown in Settings, plus whether the phone can speak at all.
class SettingsState extends Equatable {
  const SettingsState({
    required this.announceCallers,
    required this.announceWhenSilent,
    this.speechEngineMissing = false,
  });

  final bool announceCallers;
  final bool announceWhenSilent;

  /// True when the phone has no text-to-speech engine, so announcements cannot be heard.
  final bool speechEngineMissing;

  SettingsState copyWith({bool? announceCallers, bool? announceWhenSilent, bool? speechEngineMissing}) => SettingsState(
    announceCallers: announceCallers ?? this.announceCallers,
    announceWhenSilent: announceWhenSilent ?? this.announceWhenSilent,
    speechEngineMissing: speechEngineMissing ?? this.speechEngineMissing,
  );

  @override
  List<Object?> get props => [announceCallers, announceWhenSilent, speechEngineMissing];
}

/// Reads and saves the announcement settings, plays a test announcement and checks the phone can speak.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required SettingsRepository settings,
    required SetupRepository setup,
    required TtsService tts,
    required AnnouncementAudioRepository audio,
  }) : _settings = settings,
       _setup = setup,
       _tts = tts,
       _audio = audio,
       super(
         SettingsState(announceCallers: settings.announceCallers, announceWhenSilent: settings.announceWhenSilent),
       ) {
    checkSpeechEngine();
  }

  final SettingsRepository _settings;
  final SetupRepository _setup;
  final TtsService _tts;
  final AnnouncementAudioRepository _audio;

  Future<void> setAnnounceCallers(bool value) async {
    await _settings.setAnnounceCallers(value);
    emit(state.copyWith(announceCallers: value));
  }

  Future<void> setAnnounceWhenSilent(bool value) async {
    await _settings.setAnnounceWhenSilent(value);
    emit(state.copyWith(announceWhenSilent: value));
  }

  /// Looks again whether the phone has a speech engine (e.g. after the user installed one).
  Future<void> checkSpeechEngine() async {
    final hasEngine = await _tts.hasSpeechEngine();
    if (!isClosed) emit(state.copyWith(speechEngineMissing: !hasEngine));
  }

  /// Opens the Play Store (no engine) or the phone's speech settings so announcements can work.
  Future<void> openSpeechSetup() => _setup.openSpeechSetup();

  /// Speaks a sample exactly as loud as a real announcement (speech volume up, then put back),
  /// so the user hears the real voice and volume. It plays even in silent mode because the user asked for it.
  Future<void> playTestAnnouncement() async {
    await checkSpeechEngine();
    final volumeRaised = await _audio.begin(allowWhenSilent: true);
    try {
      await _tts.speak('${AppStrings.announcePhonePrefix} ${AppStrings.testCallerName}.');
    } finally {
      if (volumeRaised) await _audio.end();
    }
  }
}
