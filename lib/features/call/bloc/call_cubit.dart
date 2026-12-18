import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/call_models.dart';
import '../../../data/repositories/call_repository.dart';
import 'call_state.dart';

/// Global call brain: mirrors Android's call state and sends call actions (answer, mute, hold...).
class CallCubit extends Cubit<CallState> {
  CallCubit(this._repository, {Duration holdWait = AppConstants.holdConfirmWait})
    : _holdWait = holdWait,
      super(const CallState()) {
    _subscription = _repository.snapshots.listen(_onSnapshot, onError: (Object _) {});
  }

  final CallRepository _repository;
  final Duration _holdWait;
  StreamSubscription<CallSnapshot>? _subscription;

  // One timer per Hold/Resume tap: if the network has not confirmed it by then, the button shows the real state.
  final Map<String, Timer> _holdTimers = {};

  void _onSnapshot(CallSnapshot snapshot) {
    final waiting = _stillWaiting(snapshot, state.holdRequests);
    for (final id in state.holdRequests.keys) {
      if (!waiting.containsKey(id)) _holdTimers.remove(id)?.cancel();
    }
    emit(CallState(snapshot: snapshot, holdRequests: waiting));
  }

  // A Hold/Resume tap is done once the call really is held/resumed, or has ended.
  static Map<String, bool> _stillWaiting(CallSnapshot snapshot, Map<String, bool> requests) {
    if (requests.isEmpty) return requests;
    final waiting = <String, bool>{};
    requests.forEach((id, hold) {
      final call = snapshot.calls.where((c) => c.id == id).firstOrNull;
      if (call != null && !call.isEnded && call.isOnHold != hold) waiting[id] = hold;
    });
    return waiting;
  }

  /// Starts a phone call to the number.
  Future<PlaceCallResult> placeCall(String number) => _repository.placeCall(number);

  /// Answers whatever is ringing (phone call first, then WhatsApp).
  Future<void> answerRinging() async {
    final ringing = state.ringingCall;
    if (ringing != null) {
      await _repository.answer(ringing.id);
    } else if (state.whatsAppCall != null) {
      await _repository.answerWhatsApp();
    }
  }

  /// Declines whatever is ringing.
  Future<void> rejectRinging() async {
    final ringing = state.ringingCall;
    if (ringing != null) {
      await _repository.reject(ringing.id);
    } else if (state.whatsAppCall != null) {
      await _repository.declineWhatsApp();
    }
  }

  /// Declines the ringing phone call and texts the caller the chosen message.
  Future<void> rejectRingingWithMessage(String message) async {
    final ringing = state.ringingCall;
    if (ringing != null) await _repository.rejectWithMessage(ringing.id, message);
  }

  /// Stops the ringtone (and the announcement) without answering or declining the call.
  Future<void> silenceRinging() => _repository.silenceRinging();

  /// Tells Android the user hid the incoming screen (it goes back to the previous app if a call opened this one).
  Future<void> hideIncomingScreen() => _repository.hideIncomingCall();

  /// Call waiting: ends the current call and answers the new one.
  Future<void> endCurrentAndAnswer() async {
    final ringing = state.ringingCall;
    if (ringing != null) await _repository.endOthersAndAnswer(ringing.id);
  }

  Future<void> hangup(PhoneCall call) => _repository.hangup(call.id);

  Future<void> toggleMute() => _repository.setMuted(!state.audio.muted);

  Future<void> toggleSpeaker() =>
      _repository.setAudioRoute(state.audio.isSpeakerOn ? AudioRoute.earpiece : AudioRoute.speaker);

  Future<void> toggleBluetooth() =>
      _repository.setAudioRoute(state.audio.route == AudioRoute.bluetooth ? AudioRoute.earpiece : AudioRoute.bluetooth);

  /// Holds or resumes the call. The button changes at once ("Holding…"/"Resuming…") and settles when the
  /// network confirms; the microphone is never touched.
  Future<void> toggleHold(PhoneCall call) async {
    final hold = !state.showsHeld(call);
    _holdTimers.remove(call.id)?.cancel();
    _holdTimers[call.id] = Timer(_holdWait, () => _clearHoldRequest(call.id));
    emit(CallState(snapshot: state.snapshot, holdRequests: {...state.holdRequests, call.id: hold}));
    final sent = await _repository.setHold(call.id, hold: hold);
    if (!sent) _clearHoldRequest(call.id);
  }

  void _clearHoldRequest(String id) {
    _holdTimers.remove(id)?.cancel();
    if (isClosed || !state.holdRequests.containsKey(id)) return;
    emit(CallState(snapshot: state.snapshot, holdRequests: Map.of(state.holdRequests)..remove(id)));
  }

  /// A call keypad key was touched: its tone plays until [stopDtmf], like the phone's own keypad
  /// (works while the call is still ringing out, e.g. # to skip an operator's pre-call message).
  Future<void> startDtmf(String digit) => _repository.startDtmf(digit);

  /// The key was let go.
  Future<void> stopDtmf() => _repository.stopDtmf();

  Future<void> merge() => _repository.merge();

  Future<void> swap() => _repository.swap();

  Future<void> selectSim(PhoneCall call, PhoneAccountOption account) => _repository.selectAccount(call.id, account.id);

  @override
  Future<void> close() async {
    for (final timer in _holdTimers.values) {
      timer.cancel();
    }
    await _subscription?.cancel();
    return super.close();
  }
}
