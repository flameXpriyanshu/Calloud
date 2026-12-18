/// Small helpers for reading, comparing and showing phone numbers.
class PhoneNumberUtils {
  PhoneNumberUtils._();

  static final RegExp _nonDialable = RegExp(r'[^0-9+*#]');
  static final RegExp _digitsOnly = RegExp(r'[^0-9]');

  /// Keeps only characters you can dial: digits, +, * and #.
  static String dialable(String input) => input.replaceAll(_nonDialable, '');

  /// Keeps only the digits.
  static String digits(String input) => input.replaceAll(_digitsOnly, '');

  /// A key used to compare numbers: "+91 98765 43210" and "098765-43210" give the same key.
  static String matchKey(String number) {
    final d = digits(number);
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  /// True if two numbers belong to the same phone line.
  static bool sameNumber(String a, String b) {
    final keyA = matchKey(a);
    return keyA.isNotEmpty && keyA == matchKey(b);
  }

  /// Makes a number easier to read: "9876543210" → "98765 43210".
  static String format(String number) {
    final clean = dialable(number);
    if (clean.isEmpty) return number.trim();
    if (clean.contains('*') || clean.contains('#')) return clean;
    final hasPlus = clean.startsWith('+');
    final d = digits(clean);
    if (d.length == 10) return '${hasPlus ? '+' : ''}${d.substring(0, 5)} ${d.substring(5)}';
    if (hasPlus && d.length > 10) {
      final country = d.substring(0, d.length - 10);
      final local = d.substring(d.length - 10);
      return '+$country ${local.substring(0, 5)} ${local.substring(5)}';
    }
    return clean;
  }

  /// Turns a number into spoken words, one per digit: "+91 90" → "plus nine one nine zero" (so 0 is never read as the letter O).
  static String spokenDigits(String number, {required String plusWord, required List<String> digitWords}) {
    final clean = number.replaceAll(RegExp(r'[^0-9+]'), '');
    return clean.split('').map((c) => c == '+' ? plusWord : digitWords[int.parse(c)]).join(' ');
  }

  /// True when a text looks like a phone number rather than a name.
  static bool looksLikeNumber(String text) {
    final trimmed = text.trim();
    return RegExp(r'^[+\d][\d\s\-().]{5,}$').hasMatch(trimmed) && digits(trimmed).length >= 6;
  }
}
