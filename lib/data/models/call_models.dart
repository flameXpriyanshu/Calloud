import 'package:equatable/equatable.dart';

import '../../core/utils/map_reader.dart';

/// Where a call currently stands.
enum CallStatus { ringing, dialing, connecting, active, holding, disconnecting, disconnected, selectAccount }

/// Where the caller's name came from.
enum NameSource { contact, operator, unknown }

/// Where call audio is playing.
enum AudioRoute { earpiece, speaker, bluetooth, wired }

/// One SIM the user can pick for an outgoing call (dual-SIM phones).
class PhoneAccountOption extends Equatable {
  const PhoneAccountOption({required this.id, required this.label});

  factory PhoneAccountOption.fromMap(Map<String, dynamic> map) =>
      PhoneAccountOption(id: MapReader.string(map, 'id'), label: MapReader.string(map, 'label'));

  final String id;
  final String label;

  @override
  List<Object?> get props => [id, label];
}

/// One regular phone call as reported by Android.
class PhoneCall extends Equatable {
  const PhoneCall({
    required this.id,
    required this.number,
    required this.name,
    required this.nameSource,
    required this.status,
    required this.isIncoming,
    this.isConference = false,
    this.conferenceSize = 0,
    this.connectedAt,
    this.canHold = false,
    this.canMerge = false,
    this.canSwap = false,
    this.isMerging = false,
    this.isPrivate = false,
    this.isSilenced = false,
    this.accounts = const [],
  });

  factory PhoneCall.fromMap(Map<String, dynamic> map) {
    final connectMillis = MapReader.integer(map, 'connectTimeMillis');
    return PhoneCall(
      id: MapReader.string(map, 'id'),
      number: MapReader.string(map, 'number'),
      name: MapReader.nullableString(map, 'name'),
      nameSource: _nameSource(MapReader.string(map, 'nameSource')),
      status: _status(MapReader.string(map, 'state')),
      isIncoming: MapReader.boolean(map, 'isIncoming'),
      isConference: MapReader.boolean(map, 'isConference'),
      conferenceSize: MapReader.integer(map, 'conferenceSize'),
      connectedAt: connectMillis > 0 ? DateTime.fromMillisecondsSinceEpoch(connectMillis) : null,
      canHold: MapReader.boolean(map, 'canHold'),
      canMerge: MapReader.boolean(map, 'canMerge'),
      canSwap: MapReader.boolean(map, 'canSwap'),
      isMerging: MapReader.boolean(map, 'isMerging'),
      isPrivate: MapReader.boolean(map, 'isPrivate'),
      isSilenced: MapReader.boolean(map, 'isSilenced'),
      accounts: MapReader.asMapList(map['accounts']).map(PhoneAccountOption.fromMap).toList(),
    );
  }

  final String id;
  final String number;
  final String? name;
  final NameSource nameSource;
  final CallStatus status;
  final bool isIncoming;
  final bool isConference;
  final int conferenceSize;
  final DateTime? connectedAt;
  final bool canHold;
  final bool canMerge;
  final bool canSwap;

  /// A merge was requested and the network is still joining the calls.
  final bool isMerging;
  final bool isPrivate;

  /// The user stopped the ringtone; the call still rings quietly.
  final bool isSilenced;
  final List<PhoneAccountOption> accounts;

  /// Name to show, or null when only the number is known.
  String? get displayName => nameSource == NameSource.unknown ? null : name;

  bool get isRinging => status == CallStatus.ringing;
  bool get isActive => status == CallStatus.active;
  bool get isOnHold => status == CallStatus.holding;
  bool get isEnded => status == CallStatus.disconnected;

  static CallStatus _status(String value) => switch (value) {
    'ringing' => CallStatus.ringing,
    'dialing' => CallStatus.dialing,
    'active' => CallStatus.active,
    'holding' => CallStatus.holding,
    'disconnecting' => CallStatus.disconnecting,
    'disconnected' => CallStatus.disconnected,
    'select_account' => CallStatus.selectAccount,
    _ => CallStatus.connecting,
  };

  static NameSource _nameSource(String value) => switch (value) {
    'contact' => NameSource.contact,
    'operator' => NameSource.operator,
    _ => NameSource.unknown,
  };

  @override
  List<Object?> get props => [
    id,
    number,
    name,
    nameSource,
    status,
    isIncoming,
    isConference,
    conferenceSize,
    connectedAt,
    canHold,
    canMerge,
    canSwap,
    isMerging,
    isPrivate,
    isSilenced,
    accounts,
  ];
}

/// Mute and speaker status of the current call.
class CallAudio extends Equatable {
  const CallAudio({this.muted = false, this.route = AudioRoute.earpiece, this.supportsBluetooth = false});

  factory CallAudio.fromMap(Map<String, dynamic> map) => CallAudio(
    muted: MapReader.boolean(map, 'muted'),
    route: switch (MapReader.string(map, 'route')) {
      'speaker' => AudioRoute.speaker,
      'bluetooth' => AudioRoute.bluetooth,
      'wired' => AudioRoute.wired,
      _ => AudioRoute.earpiece,
    },
    supportsBluetooth: MapReader.boolean(map, 'supportsBluetooth'),
  );

  final bool muted;
  final AudioRoute route;
  final bool supportsBluetooth;

  bool get isSpeakerOn => route == AudioRoute.speaker;

  @override
  List<Object?> get props => [muted, route, supportsBluetooth];
}

/// A WhatsApp call that is ringing right now (seen through its notification).
class WhatsAppCall extends Equatable {
  const WhatsAppCall({required this.id, this.name, this.number, this.isVideo = false, this.packageName});

  factory WhatsAppCall.fromMap(Map<String, dynamic> map) => WhatsAppCall(
    id: MapReader.string(map, 'id'),
    name: MapReader.nullableString(map, 'name'),
    number: MapReader.nullableString(map, 'number'),
    isVideo: MapReader.boolean(map, 'isVideo'),
    packageName: MapReader.nullableString(map, 'package'),
  );

  final String id;
  final String? name;
  final String? number;
  final bool isVideo;
  final String? packageName;

  @override
  List<Object?> get props => [id, name, number, isVideo, packageName];
}

/// Everything about calls at one moment: phone calls, audio and a ringing WhatsApp call.
class CallSnapshot extends Equatable {
  const CallSnapshot({this.calls = const [], this.audio = const CallAudio(), this.whatsAppCall});

  factory CallSnapshot.fromMap(Map<String, dynamic> map) {
    final whatsApp = map['whatsapp'];
    return CallSnapshot(
      calls: MapReader.asMapList(map['calls']).map(PhoneCall.fromMap).toList(),
      audio: CallAudio.fromMap(MapReader.asMap(map['audio'])),
      whatsAppCall: whatsApp == null ? null : WhatsAppCall.fromMap(MapReader.asMap(whatsApp)),
    );
  }

  static const CallSnapshot empty = CallSnapshot();

  final List<PhoneCall> calls;
  final CallAudio audio;
  final WhatsAppCall? whatsAppCall;

  @override
  List<Object?> get props => [calls, audio, whatsAppCall];
}
