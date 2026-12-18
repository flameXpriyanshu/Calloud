import 'package:flutter/services.dart';

import '../../core/constants/channel_names.dart';
import '../../core/utils/map_reader.dart';

/// Thin wrapper that sends call actions to Android and receives live call updates.
class NativeCallsApi {
  NativeCallsApi({MethodChannel? channel, EventChannel? events})
    : _channel = channel ?? const MethodChannel(ChannelNames.calls),
      _events = events ?? const EventChannel(ChannelNames.callEvents);

  final MethodChannel _channel;
  final EventChannel _events;
  Stream<Map<String, dynamic>>? _updates;

  /// Live call updates; created once and shared because Android supports one listener.
  Stream<Map<String, dynamic>> updates() => _updates ??= _events.receiveBroadcastStream().map(MapReader.asMap);

  Future<Map<String, dynamic>> snapshot() async => MapReader.asMap(await _channel.invokeMethod<Object?>('getSnapshot'));

  Future<void> placeCall(String number) => _channel.invokeMethod<bool>('placeCall', {'number': number});

  Future<bool> answer(String id) => _bool('answer', {'id': id});
  Future<bool> reject(String id) => _bool('reject', {'id': id});
  Future<bool> rejectWithMessage(String id, String message) =>
      _bool('rejectWithMessage', {'id': id, 'message': message});

  /// Stops the ringtone; the call keeps ringing quietly.
  Future<bool> silenceRinging() => _bool('silenceRinging');

  /// Hides the incoming screen; true when the app went back to the app the user was using.
  Future<bool> hideIncomingCall() => _bool('hideIncomingCall');
  Future<bool> hangup(String id) => _bool('hangup', {'id': id});
  Future<bool> endOthersAndAnswer(String id) => _bool('endOthersAndAnswer', {'id': id});
  Future<bool> setHold(String id, bool hold) => _bool('setHold', {'id': id, 'hold': hold});
  Future<bool> setMuted(bool muted) => _bool('setMuted', {'muted': muted});
  Future<bool> setAudioRoute(String route) => _bool('setAudioRoute', {'route': route});
  Future<bool> playDtmf(String digit) => _bool('playDtmf', {'digit': digit});
  Future<bool> startDtmf(String digit) => _bool('startDtmf', {'digit': digit});
  Future<bool> stopDtmf() => _bool('stopDtmf');
  Future<bool> merge() => _bool('merge');
  Future<bool> swap() => _bool('swap');
  Future<bool> selectAccount(String id, String accountId) => _bool('selectAccount', {'id': id, 'accountId': accountId});
  Future<bool> answerWhatsApp() => _bool('answerWhatsApp');
  Future<bool> declineWhatsApp() => _bool('declineWhatsApp');

  Future<bool> _bool(String method, [Map<String, Object?>? args]) async =>
      await _channel.invokeMethod<bool>(method, args) ?? false;
}
