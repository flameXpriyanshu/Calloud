import 'package:flutter/services.dart';

import '../../core/constants/channel_names.dart';
import '../../core/utils/map_reader.dart';

/// Thin wrapper that reads phone data (history, contacts, block list, missed calls) from Android.
class NativeDataApi {
  NativeDataApi({MethodChannel? channel, EventChannel? changes})
    : _channel = channel ?? const MethodChannel(ChannelNames.data),
      _changeEvents = changes ?? const EventChannel(ChannelNames.dataEvents);

  final MethodChannel _channel;
  final EventChannel _changeEvents;
  Stream<String>? _changes;

  /// What just changed on the phone: "callLog", "contacts", "blocked" or "whatsAppCalls".
  Stream<String> changes() => _changes ??= _changeEvents.receiveBroadcastStream().map(
    (event) => MapReader.string(MapReader.asMap(event), 'kind'),
  );

  /// Asks Android to start reporting changes (again after a permission is granted).
  Future<void> watchChanges() => _channel.invokeMethod<bool>('watchChanges');

  Future<List<Map<String, dynamic>>> callLog(int limit) => _list('getCallLog', {'limit': limit});
  Future<List<Map<String, dynamic>>> contacts() => _list('getContacts');
  Future<List<Map<String, dynamic>>> blockedNumbers() => _list('getBlockedNumbers');
  Future<List<Map<String, dynamic>>> missedCalls() => _list('getMissedCalls');
  Future<List<Map<String, dynamic>>> whatsAppCallLog() => _list('getWhatsAppCallLog');

  Future<bool> blockNumber(String number) async =>
      await _channel.invokeMethod<bool>('blockNumber', {'number': number}) ?? false;

  Future<bool> unblockNumber(String number) async =>
      await _channel.invokeMethod<bool>('unblockNumber', {'number': number}) ?? false;

  Future<void> clearMissedCalls() => _channel.invokeMethod<bool>('clearMissedCalls');

  /// Remembers that the summary showed these missed calls, so it does not pop up again for them.
  Future<void> markMissedCallsSeen(List<String> ids) =>
      _channel.invokeMethod<bool>('markMissedCallsSeen', {'ids': ids});

  /// Returns "chat", "app", "not_installed" or "failed".
  Future<String> openWhatsAppChat({String? name, String? number, String? packageName}) async =>
      await _channel.invokeMethod<String>('openWhatsAppChat', {
        'name': name,
        'number': number,
        'package': packageName,
      }) ??
      'failed';

  Future<List<Map<String, dynamic>>> _list(String method, [Map<String, Object?>? args]) async =>
      MapReader.asMapList(await _channel.invokeMethod<Object?>(method, args));
}
