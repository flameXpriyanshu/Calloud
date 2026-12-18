import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:calloud/core/utils/load_status.dart';
import 'package:calloud/data/models/contact.dart';
import 'package:calloud/data/platform/native_data_api.dart';
import 'package:calloud/data/repositories/phone_data_repositories.dart';
import 'package:calloud/features/contacts/bloc/contacts_cubit.dart';
import 'package:calloud/features/contacts/helpers/contact_sections.dart';

class _MockNativeDataApi extends Mock implements NativeDataApi {}

Contact _contact(String id, String name, {bool starred = false}) => Contact(
  id: id,
  name: name,
  phones: [ContactPhone(number: '90000000$id', label: 'Mobile')],
  starred: starred,
);

void main() {
  test('contacts are grouped under A–Z; numbers and other scripts go under # at the end', () {
    final rows = ContactSections.build([
      _contact('1', '9876 shop'),
      _contact('2', 'asha'),
      _contact('3', 'Amit'),
      _contact('4', 'Rahul'),
      _contact('5', 'राहुल'),
    ]);
    expect(rows.map((r) => r.isHeading ? r.heading : r.contact!.name).toList(), [
      'A',
      'asha',
      'Amit',
      'R',
      'Rahul',
      '#',
      '9876 shop',
      'राहुल',
    ]);
  });

  test('favourites are the starred contacts, hidden while searching', () {
    final state = ContactsState(
      status: LoadStatus.ready,
      all: [_contact('1', 'Asha', starred: true), _contact('2', 'Rahul')],
    );
    expect(state.favourites.map((c) => c.name), ['Asha']);
    expect(state.copyWith(query: 'ra').favourites, isEmpty);
  });

  test('a contact is starred when Android marks any of its numbers as starred', () async {
    final api = _MockNativeDataApi();
    when(api.contacts).thenAnswer(
      (_) async => [
        {'contactId': '1', 'name': 'Asha', 'number': '9000000001', 'label': 'Mobile', 'starred': true},
        {'contactId': '2', 'name': 'Rahul', 'number': '9000000002', 'label': 'Mobile', 'starred': false},
        {'contactId': '3', 'name': 'Old app data', 'number': '9000000003', 'label': 'Mobile'},
      ],
    );
    final contacts = await ContactsRepository(api).fetch();
    expect({for (final c in contacts) c.name: c.starred}, {'Asha': true, 'Rahul': false, 'Old app data': false});
  });
}
