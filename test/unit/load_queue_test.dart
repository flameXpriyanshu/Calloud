import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/utils/load_queue.dart';

void main() {
  test('a load asked for while one runs is not lost: it runs once more right after', () async {
    final queue = LoadQueue();
    var runs = 0;
    final gate = Completer<void>();
    Future<void> load() async {
      runs++;
      if (runs == 1) await gate.future;
    }

    final first = queue.run(load);
    // Three more requests while the first is still running (e.g. a call ended and contacts synced).
    final second = queue.run(load);
    unawaited(queue.run(load));
    unawaited(queue.run(load));
    expect(runs, 1);

    gate.complete();
    await Future.wait([first, second]);
    // One extra load picks up everything that changed meanwhile.
    expect(runs, 2);

    // Later requests start fresh.
    await queue.run(load);
    expect(runs, 3);
  });

  test('a failing load does not block the next one', () async {
    final queue = LoadQueue();
    await expectLater(queue.run(() async => throw StateError('no data')), throwsStateError);
    var ran = false;
    await queue.run(() async => ran = true);
    expect(ran, isTrue);
  });
}
