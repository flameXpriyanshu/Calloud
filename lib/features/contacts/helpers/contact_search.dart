import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/contact.dart';

/// Finds contacts by name or by part of a number.
class ContactSearch {
  ContactSearch._();

  static List<Contact> filter(List<Contact> contacts, String query) {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return contacts;
    final digits = PhoneNumberUtils.digits(text);
    return contacts.where((contact) {
      if (contact.name.toLowerCase().contains(text)) return true;
      if (digits.isEmpty) return false;
      return contact.phones.any((p) => PhoneNumberUtils.digits(p.number).contains(digits));
    }).toList();
  }
}
