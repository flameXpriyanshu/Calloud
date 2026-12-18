/// One key of the dial pad, e.g. "2" with letters "ABC".
class DialPadKey {
  const DialPadKey(this.digit, [this.letters = '', this.longPressValue]);

  final String digit;
  final String letters;

  /// What a long press types instead (0 → +).
  final String? longPressValue;
}

/// The 12 keys of a phone keypad in display order.
class DialPadKeys {
  DialPadKeys._();

  static const List<DialPadKey> all = [
    DialPadKey('1', ' '),
    DialPadKey('2', 'ABC'),
    DialPadKey('3', 'DEF'),
    DialPadKey('4', 'GHI'),
    DialPadKey('5', 'JKL'),
    DialPadKey('6', 'MNO'),
    DialPadKey('7', 'PQRS'),
    DialPadKey('8', 'TUV'),
    DialPadKey('9', 'WXYZ'),
    DialPadKey('*'),
    DialPadKey('0', '+', '+'),
    DialPadKey('#'),
  ];
}
