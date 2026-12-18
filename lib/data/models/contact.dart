import 'package:equatable/equatable.dart';

/// One phone number of a contact, e.g. "Mobile 98765 43210".
class ContactPhone extends Equatable {
  const ContactPhone({required this.number, required this.label});

  final String number;
  final String label;

  @override
  List<Object?> get props => [number, label];
}

/// A saved contact with all of their phone numbers.
class Contact extends Equatable {
  const Contact({required this.id, required this.name, required this.phones, this.starred = false});

  final String id;
  final String name;
  final List<ContactPhone> phones;

  /// Marked as a favourite (starred) in the phone's contacts app.
  final bool starred;

  /// The first number, used for one-tap calling.
  String get primaryNumber => phones.isEmpty ? '' : phones.first.number;

  @override
  List<Object?> get props => [id, name, phones, starred];
}
