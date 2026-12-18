import 'package:flutter/services.dart';

import '../models/call_models.dart';
import '../platform/native_calls_api.dart';

/// Why an outgoing call could not start.
enum PlaceCallResult { success, permissionDenied, failed }

/// Single source of truth for live calls: turns Android updates into [CallSnapshot]s and runs actions.
class CallRepository {
  CallRepository(this._api);

  final NativeCallsApi _api;

  /// Live call updates from Android.
  Stream<CallSnapshot> get snapshots => _api.updates().map(CallSnapshot.fromMap);

  Future<CallSnapshot> current() async => CallSnapshot.fromMap(await _api.snapshot());

  Future<PlaceCallResult> placeCall(String number) async {
    try {
      await _api.placeCall(number);
      return PlaceCallResult.success;
    } on PlatformException catch (e) {
      return e.code == 'PERMISSION_DENIED' ? PlaceCallResult.permissionDenied : PlaceCallResult.failed;
    }
  }

  Future<bool> answer(String id) => _safe(() => _api.answer(id));
  Future<bool> reject(String id) => _safe(() => _api.reject(id));
  Future<bool> rejectWithMessage(String id, String message) => _safe(() => _api.rejectWithMessage(id, message));
  Future<bool> hideIncomingCall() => _safe(_api.hideIncomingCall);
  Future<bool> silenceRinging() => _safe(_api.silenceRinging);
  Future<bool> hangup(String id) => _safe(() => _api.hangup(id));
  Future<bool> endOthersAndAnswer(String id) => _safe(() => _api.endOthersAndAnswer(id));
  Future<bool> setHold(String id, {required bool hold}) => _safe(() => _api.setHold(id, hold));
  Future<bool> setMuted(bool muted) => _safe(() => _api.setMuted(muted));
  Future<bool> setAudioRoute(AudioRoute route) => _safe(() => _api.setAudioRoute(route.name));
  Future<bool> playDtmf(String digit) => _safe(() => _api.playDtmf(digit));

  /// Starts a keypad tone that plays until [stopDtmf] (the key is held down).
  Future<bool> startDtmf(String digit) => _safe(() => _api.startDtmf(digit));

  /// Stops the keypad tone (it always plays for at least a short minimum).
  Future<bool> stopDtmf() => _safe(_api.stopDtmf);
  Future<bool> merge() => _safe(_api.merge);
  Future<bool> swap() => _safe(_api.swap);
  Future<bool> selectAccount(String callId, String accountId) => _safe(() => _api.selectAccount(callId, accountId));
  Future<bool> answerWhatsApp() => _safe(_api.answerWhatsApp);
  Future<bool> declineWhatsApp() => _safe(_api.declineWhatsApp);

  // Call actions never crash the UI; a failure simply returns false.
  Future<bool> _safe(Future<bool> Function() action) async {
    try {
      return await action();
    } on PlatformException {
      return false;
    }
  }
}
