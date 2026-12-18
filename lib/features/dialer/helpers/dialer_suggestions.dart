import 'package:equatable/equatable.dart';

import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/call_log_entry.dart';
import '../../../data/models/contact.dart';
import 'dial_pad_keys.dart';

/// One contact offered under the typed number, with the number that matched.
class DialerSuggestion extends Equatable {
  const DialerSuggestion({required this.name, required this.number});

  final String name;
  final String number;

  @override
  List<Object?> get props => [name, number];
}

/// Finds saved contacts that fit what is typed on the keypad, by number or by name letters (2 = ABC, 3 = DEF...).
class DialerSuggestions {
  DialerSuggestions._();

  /// At most this many suggestions are shown.
  static const int maxResults = 3;

  /// Suggestions start once this many digits are typed.
  static const int minDigits = 2;

  /// Letter -> keypad digit, built from the keypad itself.
  static final Map<String, String> _letterDigits = {
    for (final key in DialPadKeys.all)
      for (final letter in key.letters.trim().split('')) letter.toLowerCase(): key.digit,
  };

  /// Contacts matching the typed digits: number matches first, then name matches.
  static List<DialerSuggestion> find(List<Contact> contacts, String typed) {
    final digits = PhoneNumberUtils.digits(typed);
    if (digits.length < minDigits) return const [];
    final byNumber = <DialerSuggestion>[];
    final byName = <DialerSuggestion>[];
    for (final contact in contacts) {
      final phone = contact.phones.where((p) => PhoneNumberUtils.digits(p.number).contains(digits)).firstOrNull;
      if (phone != null) {
        byNumber.add(DialerSuggestion(name: contact.name, number: phone.number));
      } else if (contact.phones.isNotEmpty && _nameMatches(contact.name, digits)) {
        byName.add(DialerSuggestion(name: contact.name, number: contact.primaryNumber));
      }
      if (byNumber.length >= maxResults) break;
    }
    return [...byNumber, ...byName].take(maxResults).toList();
  }

  /// The saved name for exactly the typed number, if there is one.
  static String? exactName(List<Contact> contacts, String typed) {
    if (PhoneNumberUtils.digits(typed).length < minDigits) return null;
    for (final contact in contacts) {
      if (contact.phones.any((p) => PhoneNumberUtils.sameNumber(p.number, typed))) return contact.name;
    }
    return null;
  }

  /// The newest number the user called themselves (for "tap Call to bring back the last number").
  static String? lastDialed(List<CallLogEntry> history) {
    for (final entry in history) {
      if (entry.type == CallLogType.outgoing && !entry.isPrivate && entry.number.isNotEmpty) return entry.number;
    }
    return null;
  }

  /// A word or the whole name typed on the keypad, e.g. "Rahul" = 72485.
  static bool _nameMatches(String name, String digits) {
    final words = name.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.any((w) => _keypadDigits(w).startsWith(digits))) return true;
    return _keypadDigits(words.join()).startsWith(digits);
  }

  static String _keypadDigits(String text) => text.split('').map((c) => _letterDigits[c] ?? '').join();
}
