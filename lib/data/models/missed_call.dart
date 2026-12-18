import 'package:equatable/equatable.dart';

import '../../core/utils/map_reader.dart';

/// Whether a missed call was a normal phone call or a WhatsApp call.
enum MissedCallType { phone, whatsApp }

/// One missed call waiting in the summary.
class MissedCall extends Equatable {
  const MissedCall({
    required this.id,
    required this.type,
    required this.time,
    this.name,
    this.number,
    this.packageName,
  });

  factory MissedCall.fromMap(Map<String, dynamic> map) => MissedCall(
    id: MapReader.string(map, 'id'),
    type: MapReader.string(map, 'type') == 'whatsapp' ? MissedCallType.whatsApp : MissedCallType.phone,
    name: MapReader.nullableString(map, 'name'),
    number: MapReader.nullableString(map, 'number'),
    packageName: MapReader.nullableString(map, 'package'),
    time: DateTime.fromMillisecondsSinceEpoch(MapReader.integer(map, 'timestamp')),
  );

  final String id;
  final MissedCallType type;
  final String? name;
  final String? number;

  /// Which WhatsApp app the call came from (WhatsApp or WhatsApp Business).
  final String? packageName;
  final DateTime time;

  @override
  List<Object?> get props => [id, type, name, number, packageName, time];
}
