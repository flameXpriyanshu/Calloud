import 'package:equatable/equatable.dart';

import '../../core/utils/map_reader.dart';

/// Kind of call in the history (numbers match Android's CallLog.Calls.TYPE).
enum CallLogType { incoming, outgoing, missed, voicemail, rejected, blocked, other }

/// One row of the phone's call history.
class CallLogEntry extends Equatable {
  const CallLogEntry({
    required this.id,
    required this.number,
    required this.name,
    required this.type,
    required this.date,
    required this.duration,
    required this.isPrivate,
    this.simSlot,
    this.simName,
  });

  factory CallLogEntry.fromMap(Map<String, dynamic> map) => CallLogEntry(
    id: MapReader.string(map, 'id'),
    number: MapReader.string(map, 'number'),
    name: MapReader.nullableString(map, 'name'),
    type: typeFromAndroid(MapReader.integer(map, 'type')),
    date: DateTime.fromMillisecondsSinceEpoch(MapReader.integer(map, 'date')),
    duration: Duration(seconds: MapReader.integer(map, 'duration')),
    isPrivate: MapReader.boolean(map, 'isPrivate'),
    simSlot: map['simSlot'] == null ? null : MapReader.integer(map, 'simSlot'),
    simName: MapReader.nullableString(map, 'simName'),
  );

  final String id;
  final String number;
  final String? name;
  final CallLogType type;
  final DateTime date;
  final Duration duration;

  /// Hidden or unknown caller: cannot be called back or blocked.
  final bool isPrivate;

  /// Which SIM the call used (1 or 2), when Android records it.
  final int? simSlot;

  /// That SIM's carrier name, such as "Jio".
  final String? simName;

  bool get canCallBack => !isPrivate && number.isNotEmpty;

  /// Converts Android's number code to our type.
  static CallLogType typeFromAndroid(int value) => switch (value) {
    1 => CallLogType.incoming,
    2 => CallLogType.outgoing,
    3 => CallLogType.missed,
    4 => CallLogType.voicemail,
    5 => CallLogType.rejected,
    6 => CallLogType.blocked,
    _ => CallLogType.other,
  };

  @override
  List<Object?> get props => [id, number, name, type, date, duration, isPrivate, simSlot, simName];
}
