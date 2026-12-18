/// Runs a list's loads one at a time without losing any: a load asked for while one is running makes
/// one more load run right after it, so the newest data from Android always ends up on screen.
class LoadQueue {
  Future<void>? _running;
  bool _again = false;

  /// Starts [load], or (if a load is running) asks for one more and waits for both.
  Future<void> run(Future<void> Function() load) {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    final next = _drain(load);
    _running = next;
    return next;
  }

  Future<void> _drain(Future<void> Function() load) async {
    try {
      do {
        _again = false;
        await load();
      } while (_again);
    } finally {
      _running = null;
    }
  }
}
