import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../models/blocked_number.dart';
import '../models/call_log_entry.dart';
import '../models/contact.dart';
import '../models/missed_call.dart';
import '../models/whatsapp_call_entry.dart';
import '../platform/native_data_api.dart';

/// Thrown when Android refused an action because a permission or the default-app role is missing.
class PermissionDeniedException implements Exception {
  const PermissionDeniedException([this.message]);
  final String? message;
}

/// Turns Android's "permission denied" error into [PermissionDeniedException].
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on PlatformException catch (e) {
    if (e.code == 'PERMISSION_DENIED') throw PermissionDeniedException(e.message);
    rethrow;
  }
}

/// Reads the phone's call history.
class CallLogRepository {
  CallLogRepository(this._api);
  final NativeDataApi _api;

  Future<List<CallLogEntry>> fetch({int limit = AppConstants.callLogLimit}) => _guard(() async {
    final rows = await _api.callLog(limit);
    return rows.map(CallLogEntry.fromMap).toList();
  });

  /// The WhatsApp calls the app saw ring, newest first (kept by the app itself).
  Future<List<WhatsAppCallEntry>> fetchWhatsApp() async {
    final rows = await _api.whatsAppCallLog();
    return rows.map(WhatsAppCallEntry.fromMap).toList();
  }

  /// Opens the WhatsApp chat with this caller (or WhatsApp itself when the number is unknown).
  Future<WhatsAppOpenResult> openWhatsAppChat(WhatsAppCallEntry entry) async {
    try {
      final result = await _api.openWhatsAppChat(
        name: entry.name,
        number: entry.number,
        packageName: entry.packageName,
      );
      return switch (result) {
        'chat' => WhatsAppOpenResult.chatOpened,
        'app' => WhatsAppOpenResult.appOpened,
        'not_installed' => WhatsAppOpenResult.notInstalled,
        _ => WhatsAppOpenResult.failed,
      };
    } on PlatformException {
      return WhatsAppOpenResult.failed;
    }
  }
}

/// Reads saved contacts and groups numbers by person.
class ContactsRepository {
  ContactsRepository(this._api);
  final NativeDataApi _api;

  Future<List<Contact>> fetch() => _guard(() async {
    final rows = await _api.contacts();
    final byId = <String, List<ContactPhone>>{};
    final names = <String, String>{};
    final starred = <String>{};
    for (final row in rows) {
      final id = row['contactId']?.toString() ?? '';
      names[id] = row['name']?.toString() ?? '';
      if (row['starred'] == true) starred.add(id);
      byId
          .putIfAbsent(id, () => [])
          .add(ContactPhone(number: row['number']?.toString() ?? '', label: row['label']?.toString() ?? ''));
    }
    return byId.entries
        .map((e) => Contact(id: e.key, name: names[e.key] ?? '', phones: e.value, starred: starred.contains(e.key)))
        .toList();
  });
}

/// Reads and changes the phone's block list.
class BlockRepository {
  BlockRepository(this._api);
  final NativeDataApi _api;

  Future<List<BlockedNumber>> fetch() => _guard(() async {
    final rows = await _api.blockedNumbers();
    return rows.map(BlockedNumber.fromMap).toList();
  });

  Future<bool> block(String number) => _guard(() => _api.blockNumber(number));

  Future<bool> unblock(String number) => _guard(() => _api.unblockNumber(number));
}

/// Result of trying to open a WhatsApp chat.
enum WhatsAppOpenResult { chatOpened, appOpened, notInstalled, failed }

/// Reads and clears the missed-call summary.
class MissedCallRepository {
  MissedCallRepository(this._api);
  final NativeDataApi _api;

  Future<List<MissedCall>> fetch() async {
    final rows = await _api.missedCalls();
    return rows.map(MissedCall.fromMap).toList();
  }

  Future<void> clear() => _api.clearMissedCalls();

  /// The summary showed these calls; unlocking the phone will not open it again just for them.
  Future<void> markSeen(List<MissedCall> calls) async {
    if (calls.isEmpty) return;
    try {
      await _api.markMissedCallsSeen(calls.map((c) => c.id).toList());
    } on PlatformException {
      // Worst case the summary shows once more.
    }
  }

  Future<WhatsAppOpenResult> openWhatsAppChat(MissedCall call) async {
    try {
      final result = await _api.openWhatsAppChat(name: call.name, number: call.number, packageName: call.packageName);
      return switch (result) {
        'chat' => WhatsAppOpenResult.chatOpened,
        'app' => WhatsAppOpenResult.appOpened,
        'not_installed' => WhatsAppOpenResult.notInstalled,
        _ => WhatsAppOpenResult.failed,
      };
    } on PlatformException {
      return WhatsAppOpenResult.failed;
    }
  }
}

/// Which list changed on the phone.
enum PhoneDataChange { callLog, contacts, blocked, whatsAppCalls }

/// Reports changes to the call history, contacts and block list as they happen, so every screen updates at once.
class PhoneDataChanges {
  PhoneDataChanges(this._api);
  final NativeDataApi _api;

  /// One event per change (several can arrive together, e.g. while contacts sync).
  Stream<PhoneDataChange> get changes => _api.changes().map(_parse).where((c) => c != null).cast<PhoneDataChange>();

  /// Starts watching what the app is allowed to read now; safe to call again after permissions change.
  Future<void> watch() async {
    try {
      await _api.watchChanges();
    } on PlatformException {
      // Lists still refresh when the app comes back to the front.
    } on MissingPluginException {
      // Not running on Android (tests).
    }
  }

  static PhoneDataChange? _parse(String kind) => switch (kind) {
    'callLog' => PhoneDataChange.callLog,
    'contacts' => PhoneDataChange.contacts,
    'blocked' => PhoneDataChange.blocked,
    'whatsAppCalls' => PhoneDataChange.whatsAppCalls,
    _ => null,
  };
}
