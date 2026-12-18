import '../../../core/constants/app_strings.dart';
import '../../../data/models/call_models.dart';

/// Text for a call's state, e.g. "Calling…" or "On hold" (null means "show the timer").
class CallStatusText {
  CallStatusText._();

  static String? of(PhoneCall call) => switch (call.status) {
    CallStatus.dialing => AppStrings.statusCalling,
    CallStatus.connecting || CallStatus.selectAccount => AppStrings.statusConnecting,
    CallStatus.ringing => AppStrings.statusRinging,
    CallStatus.holding => AppStrings.statusOnHold,
    CallStatus.disconnecting => AppStrings.statusEnding,
    CallStatus.disconnected => AppStrings.statusEnded,
    CallStatus.active => null,
  };
}
