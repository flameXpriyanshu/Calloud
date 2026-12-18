import 'package:equatable/equatable.dart';

import '../../../data/models/call_models.dart';

/// The app's view of all calls right now (a copy of what Android reported last).
class CallState extends Equatable {
  const CallState({this.snapshot = CallSnapshot.empty, this.holdRequests = const {}});

  final CallSnapshot snapshot;

  /// Hold (true) or Resume (false) the user just tapped, by call id, until Android confirms it.
  final Map<String, bool> holdRequests;

  /// What the Hold button shows: the user's tap at once, otherwise the real state.
  bool showsHeld(PhoneCall call) => holdRequests[call.id] ?? call.isOnHold;

  /// True while a Hold or Resume tap is waiting for the network to confirm it.
  bool isHoldPending(PhoneCall call) => holdRequests.containsKey(call.id);

  List<PhoneCall> get calls => snapshot.calls;
  CallAudio get audio => snapshot.audio;
  WhatsAppCall? get whatsAppCall => snapshot.whatsAppCall;

  /// The phone call that is ringing, if any.
  PhoneCall? get ringingCall => _first(calls, (c) => c.isRinging);

  /// Calls that are still going (not ringing and not finished).
  List<PhoneCall> get liveCalls => calls.where((c) => !c.isRinging && !c.isEnded).toList();

  /// True when a phone call or a WhatsApp call is ringing.
  bool get hasRingingCall => ringingCall != null || whatsAppCall != null;

  /// True when any phone call exists (including one that just ended).
  bool get hasPhoneCalls => calls.isNotEmpty;

  /// A second call is ringing while another call is already in progress.
  bool get isCallWaiting => ringingCall != null && liveCalls.isNotEmpty;

  /// The call shown big on the in-call screen.
  PhoneCall? get primaryCall {
    final nonRinging = calls.where((c) => !c.isRinging).toList();
    return _first(nonRinging, (c) => c.isActive) ??
        _first(nonRinging, (c) => !c.isOnHold && !c.isEnded) ??
        _first(nonRinging, (c) => c.isOnHold) ??
        (nonRinging.isEmpty ? null : nonRinging.first);
  }

  /// Other live calls shown in the small "on hold" strip.
  List<PhoneCall> get secondaryCalls {
    final primary = primaryCall;
    return liveCalls.where((c) => c.id != primary?.id).toList();
  }

  static PhoneCall? _first(List<PhoneCall> list, bool Function(PhoneCall) test) {
    for (final call in list) {
      if (test(call)) return call;
    }
    return null;
  }

  @override
  List<Object?> get props => [snapshot, holdRequests];
}
