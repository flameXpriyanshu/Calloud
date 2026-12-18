import 'package:equatable/equatable.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/call_models.dart';

/// What should be spoken for one ringing call ([key] identifies the call so it is announced once).
class AnnouncementRequest extends Equatable {
  const AnnouncementRequest({required this.key, required this.text});

  final String key;
  final String text;

  @override
  List<Object?> get props => [key, text];
}

/// Builds the spoken sentence, e.g. "Phone call from Rahul." or "WhatsApp call from Unknown, nine eight seven...".
class AnnouncementTextBuilder {
  AnnouncementTextBuilder._();

  /// The announcement for whatever is ringing, or null when nothing rings.
  static AnnouncementRequest? fromSnapshot(CallSnapshot snapshot) {
    for (final call in snapshot.calls) {
      if (call.isRinging) {
        // A silenced call is not announced (stops the announcement if it is speaking).
        return call.isSilenced ? null : AnnouncementRequest(key: 'phone:${call.id}', text: forPhoneCall(call));
      }
    }
    final whatsApp = snapshot.whatsAppCall;
    if (whatsApp != null) {
      return AnnouncementRequest(key: 'whatsapp:${whatsApp.id}', text: forWhatsAppCall(whatsApp));
    }
    return null;
  }

  static String forPhoneCall(PhoneCall call) =>
      '${AppStrings.announcePhonePrefix} '
      '${callerPhrase(name: call.displayName, number: call.number, isPrivate: call.isPrivate)}.';

  static String forWhatsAppCall(WhatsAppCall call) =>
      '${AppStrings.announceWhatsAppPrefix} ${callerPhrase(name: call.name, number: call.number)}.';

  /// The caller part: the name, or `Unknown, nine eight seven…` (each digit as a word) when no name is known.
  static String callerPhrase({String? name, String? number, bool isPrivate = false}) {
    if (name != null && name.trim().isNotEmpty) return name.trim();
    final digits = PhoneNumberUtils.digits(number ?? '');
    if (isPrivate || digits.isEmpty) return '${AppStrings.unknown}, ${AppStrings.announcePrivateNumber}';
    return '${AppStrings.unknown}, ${PhoneNumberUtils.spokenDigits(number!, plusWord: AppStrings.announcePlus, digitWords: AppStrings.announceDigitWords)}';
  }
}
