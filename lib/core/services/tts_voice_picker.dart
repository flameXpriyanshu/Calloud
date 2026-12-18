/// Chooses the clearest installed voice for a language from the phone's voice list.
class TtsVoicePicker {
  TtsVoicePicker._();

  /// Returns {name, locale} of the best voice for [locale], or null if the phone has none.
  static Map<String, String>? pick(Object? voices, String locale) {
    if (voices is! List) return null;
    final wanted = locale.toLowerCase();
    final candidates = <Map<String, String>>[];
    for (final raw in voices) {
      if (raw is! Map) continue;
      final voice = raw.map((key, value) => MapEntry('$key', '${value ?? ''}'));
      final voiceLocale = (voice['locale'] ?? '').toLowerCase().replaceAll('_', '-');
      // Skip other languages and voices whose sound files are not downloaded yet.
      if (voiceLocale != wanted || (voice['features'] ?? '').contains('notInstalled')) continue;
      candidates.add(voice);
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => _score(b).compareTo(_score(a)));
    final best = candidates.first;
    return {'name': best['name'] ?? '', 'locale': best['locale'] ?? ''};
  }

  // Higher is better: on-device voices first (no internet delay while ringing), then sound quality.
  static int _score(Map<String, String> voice) {
    final offline = voice['network_required'] == '1' ? 0 : 100;
    const quality = {'very high': 4, 'high': 3, 'normal': 2, 'low': 1, 'very low': 0};
    return offline + (quality[(voice['quality'] ?? '').toLowerCase()] ?? 2);
  }
}
