import 'package:flutter/services.dart';

import '../../core/constants/channel_names.dart';
import '../../core/utils/map_reader.dart';

/// Thin wrapper for phone-level requests: permissions, settings pages, volume and navigation messages.
class NativeSystemApi {
  NativeSystemApi({MethodChannel? channel, EventChannel? navigation})
    : _channel = channel ?? const MethodChannel(ChannelNames.system),
      _navigation = navigation ?? const EventChannel(ChannelNames.navigationEvents);

  final MethodChannel _channel;
  final EventChannel _navigation;
  Stream<Map<String, dynamic>>? _navigationEvents;

  Future<Map<String, dynamic>> setupStatus() async =>
      MapReader.asMap(await _channel.invokeMethod<Object?>('getSetupStatus'));

  Future<bool> requestDefaultDialer() async => await _channel.invokeMethod<bool>('requestDefaultDialer') ?? false;

  Future<Map<String, dynamic>> requestRuntimePermissions() async =>
      MapReader.asMap(await _channel.invokeMethod<Object?>('requestRuntimePermissions'));

  Future<void> openNotificationAccessSettings() => _channel.invokeMethod<void>('openNotificationAccessSettings');
  Future<void> openOverlaySettings() => _channel.invokeMethod<void>('openOverlaySettings');
  Future<void> openFullScreenIntentSettings() => _channel.invokeMethod<void>('openFullScreenIntentSettings');
  Future<void> openAppSettings() => _channel.invokeMethod<void>('openAppSettings');

  /// Opens the phone's speech settings, or the Play Store page of Google's speech engine when none is installed.
  Future<void> openSpeechSetup() => _channel.invokeMethod<void>('openSpeechSetup');

  /// Raises speech volume and lowers the ringtone; false means "don't announce" (silent mode).
  Future<bool> beginAnnouncementAudio({required bool allowWhenSilent}) async =>
      await _channel.invokeMethod<bool>('beginAnnouncementAudio', {'allowWhenSilent': allowWhenSilent}) ?? false;

  Future<void> endAnnouncementAudio() => _channel.invokeMethod<void>('endAnnouncementAudio');

  Future<void> moveToBackground() => _channel.invokeMethod<void>('moveToBackground');

  /// Opens the messages app with a new text message to this number; false if no messages app opened.
  Future<bool> sendSms(String number) async =>
      await _channel.invokeMethod<bool>('sendSms', {'number': number}) ?? false;

  /// Opens the saved contact for this number, or the contacts app ready to save it; false if nothing opened.
  Future<bool> openContactCard(String number) async =>
      await _channel.invokeMethod<bool>('openContactCard', {'number': number}) ?? false;

  /// Requests from Android to open a screen (missed calls, keypad with a number...).
  Stream<Map<String, dynamic>> navigationEvents() =>
      _navigationEvents ??= _navigation.receiveBroadcastStream().map(MapReader.asMap);
}
