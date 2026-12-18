import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/data/models/call_log_entry.dart';
import 'package:calloud/features/call_logs/helpers/call_log_formatter.dart';

import '../helpers/test_helpers.dart';

void main() {
  group('CallLogFormatter.subtitle', () {
    test('answered calls show their talk time', () {
      expect(CallLogFormatter.subtitle(logEntry('1', '9876543210')), contains('42s'));
    });

    test('missed, rejected and blocked calls never show a duration (they were not answered)', () {
      for (final type in [CallLogType.missed, CallLogType.rejected, CallLogType.blocked]) {
        expect(
          CallLogFormatter.subtitle(logEntry('1', '9876543210', type: type)),
          isNot(contains('42s')),
          reason: '$type',
        );
      }
    });
  });
}
