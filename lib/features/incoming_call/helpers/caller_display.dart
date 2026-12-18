import '../../../core/constants/app_strings.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/call_models.dart';

/// The big title and the smaller line under it on a call screen.
class CallerDisplay {
  const CallerDisplay({required this.title, required this.subtitle, required this.avatarName});

  final String title;
  final String? subtitle;

  /// Name used for the avatar initials (null shows a person icon).
  final String? avatarName;

  /// For a phone call: name + number, or the number + "Unknown caller".
  factory CallerDisplay.forPhoneCall(PhoneCall call) {
    if (call.isConference) {
      return CallerDisplay(
        title: AppStrings.conferenceCall,
        subtitle: call.conferenceSize > 0 ? AppStrings.participants(call.conferenceSize) : null,
        avatarName: null,
      );
    }
    final number = call.number.isEmpty ? null : PhoneNumberUtils.format(call.number);
    final name = call.displayName;
    if (name != null) return CallerDisplay(title: name, subtitle: number, avatarName: name);
    if (call.isPrivate || number == null) {
      return const CallerDisplay(title: AppStrings.privateNumber, subtitle: AppStrings.unknownCaller, avatarName: null);
    }
    return CallerDisplay(title: number, subtitle: AppStrings.unknownCaller, avatarName: null);
  }

  /// For a WhatsApp call: the name WhatsApp shows, or the number + "Unknown caller".
  factory CallerDisplay.forWhatsApp(WhatsAppCall call) {
    if (call.name != null) return CallerDisplay(title: call.name!, subtitle: null, avatarName: call.name);
    if (call.number != null) {
      return CallerDisplay(
        title: PhoneNumberUtils.format(call.number!),
        subtitle: AppStrings.unknownCaller,
        avatarName: null,
      );
    }
    return const CallerDisplay(title: AppStrings.unknown, subtitle: AppStrings.unknownCaller, avatarName: null);
  }
}
