import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/call_models.dart';
import 'package:calloud/features/incoming_call/helpers/announcement_text_builder.dart';

import '../helpers/test_helpers.dart';

void main() {
  group('AnnouncementTextBuilder', () {
    test('phone call from a saved contact says the name', () {
      expect(AnnouncementTextBuilder.forPhoneCall(ringingCall(name: 'Rahul')), 'Phone call from Rahul.');
    });

    test('operator caller ID name is used when there is no contact', () {
      const call = PhoneCall(
        id: 'c',
        number: '9876543210',
        name: 'SBI BANK',
        nameSource: NameSource.operator,
        status: CallStatus.ringing,
        isIncoming: true,
      );
      expect(AnnouncementTextBuilder.forPhoneCall(call), 'Phone call from SBI BANK.');
    });

    test('unknown phone caller says Unknown followed by the digits', () {
      expect(
        AnnouncementTextBuilder.forPhoneCall(ringingCall(number: '9876543210')),
        'Phone call from Unknown, nine eight seven six five four three two one zero.',
      );
    });

    test('private number is announced as Unknown, private number', () {
      const call = PhoneCall(
        id: 'c',
        number: '',
        name: null,
        nameSource: NameSource.unknown,
        status: CallStatus.ringing,
        isIncoming: true,
        isPrivate: true,
      );
      expect(AnnouncementTextBuilder.forPhoneCall(call), 'Phone call from Unknown, private number.');
    });

    test('WhatsApp call uses the WhatsApp wording', () {
      expect(
        AnnouncementTextBuilder.forWhatsAppCall(const WhatsAppCall(id: 'w', name: 'Priya')),
        'WhatsApp call from Priya.',
      );
      expect(
        AnnouncementTextBuilder.forWhatsAppCall(const WhatsAppCall(id: 'w', number: '+91 98')),
        'WhatsApp call from Unknown, plus nine one nine eight.',
      );
    });

    test('snapshot picks the ringing phone call first, then WhatsApp, else nothing', () {
      final phone = CallSnapshot(calls: [ringingCall(name: 'Amit')]);
      expect(AnnouncementTextBuilder.fromSnapshot(phone)?.key, 'phone:call_1');

      const whatsApp = CallSnapshot(
        whatsAppCall: WhatsAppCall(id: '7', name: 'Neha'),
      );
      expect(AnnouncementTextBuilder.fromSnapshot(whatsApp)?.text, 'WhatsApp call from Neha.');

      expect(AnnouncementTextBuilder.fromSnapshot(CallSnapshot.empty), isNull);
    });
  });
}
