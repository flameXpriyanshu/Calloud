/// Safe helpers for reading values out of the maps Android sends us.
class MapReader {
  MapReader._();

  /// Turns whatever Android sent into a normal map (empty if it was not a map).
  static Map<String, dynamic> asMap(Object? value) {
    if (value is Map) return value.map((key, v) => MapEntry(key.toString(), v));
    return <String, dynamic>{};
  }

  /// Turns whatever Android sent into a list of maps.
  static List<Map<String, dynamic>> asMapList(Object? value) {
    if (value is List) return value.map(asMap).toList();
    return const [];
  }

  static String string(Map<String, dynamic> map, String key, [String fallback = '']) {
    final value = map[key];
    return value == null ? fallback : value.toString();
  }

  static String? nullableString(Map<String, dynamic> map, String key) {
    final value = map[key]?.toString();
    return (value == null || value.trim().isEmpty) ? null : value;
  }

  static bool boolean(Map<String, dynamic> map, String key, [bool fallback = false]) {
    final value = map[key];
    return value is bool ? value : fallback;
  }

  static int integer(Map<String, dynamic> map, String key, [int fallback = 0]) {
    final value = map[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
