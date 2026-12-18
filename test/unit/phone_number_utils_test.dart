import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/utils/phone_number_utils.dart';

void main() {
  group('PhoneNumberUtils', () {
    test('keeps only dialable characters', () {
      expect(PhoneNumberUtils.dialable('+91 (987) 654-3210'), '+919876543210');
      expect(PhoneNumberUtils.dialable('*123#'), '*123#');
    });

    test('treats local and international forms as the same number', () {
      expect(PhoneNumberUtils.sameNumber('+91 98765 43210', '098765-43210'), isTrue);
      expect(PhoneNumberUtils.sameNumber('9876543210', '9876543211'), isFalse);
      expect(PhoneNumberUtils.sameNumber('', ''), isFalse);
    });

    test('formats numbers for reading', () {
      expect(PhoneNumberUtils.format('9876543210'), '98765 43210');
      expect(PhoneNumberUtils.format('+919876543210'), '+91 98765 43210');
      expect(PhoneNumberUtils.format('*121#'), '*121#');
    });

    test('spells numbers digit by digit as words for speech (0 is "zero", never "O")', () {
      const words = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];
      expect(PhoneNumberUtils.spokenDigits('+91 98', plusWord: 'plus', digitWords: words), 'plus nine one nine eight');
      expect(PhoneNumberUtils.spokenDigits('100-0', plusWord: 'plus', digitWords: words), 'one zero zero zero');
    });

    test('tells names and numbers apart', () {
      expect(PhoneNumberUtils.looksLikeNumber('+91 98765 43210'), isTrue);
      expect(PhoneNumberUtils.looksLikeNumber('Rahul Sharma'), isFalse);
    });
  });
}
