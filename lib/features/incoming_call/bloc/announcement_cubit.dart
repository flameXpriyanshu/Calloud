import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/tts_service.dart';
import '../../../data/repositories/system_repositories.dart';
import '../../call/bloc/call_cubit.dart';
import '../../call/bloc/call_state.dart';
import '../helpers/announcement_text_builder.dart';

/// Which call is being announced and whether speech is playing.
class AnnouncementState extends Equatable {
  const AnnouncementState({this.activeKey, this.isSpeaking = false});

  final String? activeKey;
  final bool isSpeaking;

  @override
  List<Object?> get props => [activeKey, isSpeaking];
}

/// Speaks "Phone call from …" twice (2 s apart) when a call starts ringing, and stops when it stops.
class AnnouncementCubit extends Cubit<AnnouncementState> {
  AnnouncementCubit({
    required CallCubit callCubit,
    required TtsService tts,
    required AnnouncementAudioRepository audio,
    required SettingsRepository settings,
    Future<void> Function(Duration)? delay,
  }) : _tts = tts,
       _audio = audio,
       _settings = settings,
       _delay = delay ?? Future<void>.delayed,
       super(const AnnouncementState()) {
    _subscription = callCubit.stream.listen(_onCallsChanged);
    _onCallsChanged(callCubit.state);
  }

  final TtsService _tts;
  final AnnouncementAudioRepository _audio;
  final SettingsRepository _settings;
  final Future<void> Function(Duration) _delay;
  StreamSubscription<CallState>? _subscription;

  // Each announcement gets a number; a newer number cancels older loops.
  int _session = 0;

  // True while the volume has been changed for speaking and still needs restoring.
  bool _audioChanged = false;

  void _onCallsChanged(CallState calls) {
    final request = AnnouncementTextBuilder.fromSnapshot(calls.snapshot);
    if (request?.key == state.activeKey) return;
    if (request == null) {
      stop();
    } else {
      _announce(request);
    }
  }

  Future<void> _announce(AnnouncementRequest request) async {
    final session = ++_session;
    _emitSafe(AnnouncementState(activeKey: request.key, isSpeaking: true));
    await _tts.stop();
    await _restoreAudio();
    if (session != _session) return;
    if (!_settings.announceCallers) {
      _emitSafe(AnnouncementState(activeKey: request.key));
      return;
    }

    final allowed = await _audio.begin(allowWhenSilent: _settings.announceWhenSilent);
    _audioChanged = allowed;
    if (session != _session) {
      await _restoreAudio();
      return;
    }
    if (!allowed) {
      _emitSafe(AnnouncementState(activeKey: request.key));
      return;
    }

    for (var i = 0; i < AppConstants.announcementRepeatCount; i++) {
      if (session != _session) return;
      await _tts.speak(request.text);
      final isLast = i == AppConstants.announcementRepeatCount - 1;
      if (!isLast && session == _session) await _delay(AppConstants.announcementGap);
    }

    if (session == _session) {
      await _restoreAudio();
      _emitSafe(AnnouncementState(activeKey: request.key));
    }
  }

  /// Stops speaking right away and puts the volume back.
  Future<void> stop() async {
    _session++;
    _emitSafe(const AnnouncementState());
    await _tts.stop();
    await _restoreAudio();
  }

  Future<void> _restoreAudio() async {
    if (!_audioChanged) return;
    _audioChanged = false;
    await _audio.end();
  }

  void _emitSafe(AnnouncementState next) {
    if (!isClosed) emit(next);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _session++;
    await _tts.stop();
    await _restoreAudio();
    return super.close();
  }
}
