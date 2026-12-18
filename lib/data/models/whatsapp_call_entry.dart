import 'package:equatable/equatable.dart';

import '../../core/utils/map_reader.dart';
import 'call_log_entry.dart';

/// How an incoming WhatsApp call ended, or [outgoing] for a call the user started.
enum WhatsAppCallOutcome { answered, declined, missed, outgoing }

/// One WhatsApp call the app saw on this phone (Android does not share WhatsApp's own call list).
class WhatsAppCallEntry extends Equatable {
  const WhatsAppCallEntry({
    required this.id,
    required this.outcome,
    required this.time,
    this.name,
    this.number,
    this.packageName,
  });

  factory WhatsAppCallEntry.fromMap(Map<String, dynamic> map) => WhatsAppCallEntry(
    id: MapReader.string(map, 'id'),
    outcome: switch (MapReader.string(map, 'outcome')) {
      'answered' => WhatsAppCallOutcome.answered,
      'declined' => WhatsAppCallOutcome.declined,
      'outgoing' => WhatsAppCallOutcome.outgoing,
      _ => WhatsAppCallOutcome.missed,
    },
    name: MapReader.nullableString(map, 'name'),
    number: MapReader.nullableString(map, 'number'),
    packageName: MapReader.nullableString(map, 'package'),
    time: DateTime.fromMillisecondsSinceEpoch(MapReader.integer(map, 'timestamp')),
  );

  final String id;
  final WhatsAppCallOutcome outcome;
  final String? name;
  final String? number;
  final String? packageName;
  final DateTime time;

  /// The matching phone-call type, so WhatsApp rows use the same words, icons and filters as phone rows.
  CallLogType get type => switch (outcome) {
    WhatsAppCallOutcome.answered => CallLogType.incoming,
    WhatsAppCallOutcome.declined => CallLogType.rejected,
    WhatsAppCallOutcome.missed => CallLogType.missed,
    WhatsAppCallOutcome.outgoing => CallLogType.outgoing,
  };

  @override
  List<Object?> get props => [id, outcome, name, number, packageName, time];
}
