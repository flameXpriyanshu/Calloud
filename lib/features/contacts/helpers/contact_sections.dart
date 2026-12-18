import '../../../data/models/contact.dart';

/// One row of the contacts list: either a letter heading ("A") or one contact.
class ContactListRow {
  const ContactListRow.heading(String this.heading) : contact = null;
  const ContactListRow.contact(Contact this.contact) : heading = null;

  final String? heading;
  final Contact? contact;

  bool get isHeading => heading != null;
}

/// Groups contacts under A–Z letter headings; names that do not start with a letter go under "#" at the end.
class ContactSections {
  ContactSections._();

  static const String otherHeading = '#';

  static List<ContactListRow> build(List<Contact> contacts) {
    final groups = <String, List<Contact>>{};
    for (final contact in contacts) {
      groups.putIfAbsent(letterOf(contact.name), () => []).add(contact);
    }
    final letters = groups.keys.where((key) => key != otherHeading).toList()..sort();
    if (groups.containsKey(otherHeading)) letters.add(otherHeading);
    return [
      for (final letter in letters) ...[
        ContactListRow.heading(letter),
        for (final contact in groups[letter]!) ContactListRow.contact(contact),
      ],
    ];
  }

  /// "A" for "asha", "#" for "9876" or a name in another script.
  static String letterOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return otherHeading;
    final first = trimmed[0].toUpperCase();
    return RegExp('[A-Z]').hasMatch(first) ? first : otherHeading;
  }
}
