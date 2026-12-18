import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/blocked_number.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/data/models/missed_call.dart';

void main() {
  test('call snapshot reads calls, audio and WhatsApp from Android data', () {
    final snapshot = CallSnapshot.fromMap({
      'calls': [
        {
          'id': 'call_1',
          'number': '9876543210',
          'name': 'Rahul',
          'nameSource': 'contact',
          'state': 'active',
          'isIncoming': true,
          'connectTimeMillis': 1000,
          'canHold': true,
        },
      ],
      'audio': {'muted': true, 'route': 'speaker'},
      'whatsapp': {'id': 'w1', 'name': 'Neha', 'isVideo': true},
    });
    final call = snapshot.calls.single;
    expect(call.status, CallStatus.active);
    expect(call.displayName, 'Rahul');
    expect(call.connectedAt, isNotNull);
    expect(snapshot.audio.isSpeakerOn, isTrue);
    expect(snapshot.audio.muted, isTrue);
    expect(snapshot.whatsAppCall?.isVideo, isTrue);
  });

  test('a silenced ringing call is read as silenced (older data without the flag is not)', () {
    final silenced = PhoneCall.fromMap({'id': 'c', 'number': '1', 'state': 'ringing', 'isSilenced': true});
    final older = PhoneCall.fromMap({'id': 'c', 'number': '1', 'state': 'ringing'});
    expect(silenced.isSilenced, isTrue);
    expect(older.isSilenced, isFalse);
    expect(silenced == older, isFalse);
  });

  test('unknown name source hides the name', () {
    final call = PhoneCall.fromMap({
      'id': 'c',
      'number': '1',
      'name': 'x',
      'nameSource': 'unknown',
      'state': 'ringing',
    });
    expect(call.displayName, isNull);
    expect(call.isRinging, isTrue);
  });

  test('call log entry maps Android call types', () {
    final entry = CallLogEntry.fromMap({'id': '1', 'number': '123', 'type': 3, 'date': 0, 'duration': 5});
    expect(entry.type, CallLogType.missed);
    expect(entry.canCallBack, isTrue);
    expect(CallLogEntry.typeFromAndroid(6), CallLogType.blocked);
    expect(CallLogEntry.typeFromAndroid(99), CallLogType.other);
  });

  test('blocked number and missed call parse safely', () {
    expect(BlockedNumber.fromMap({'id': 1, 'number': '999'}).id, '1');
    final missed = MissedCall.fromMap({'id': 'm', 'type': 'whatsapp', 'timestamp': 5, 'package': 'com.whatsapp'});
    expect(missed.type, MissedCallType.whatsApp);
    expect(missed.packageName, 'com.whatsapp');
  });
}
