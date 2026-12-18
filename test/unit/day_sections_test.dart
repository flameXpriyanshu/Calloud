import 'package:flutter_test/flutter_test.dart';
import 'package:calloud/core/constants/app_strings.dart';
import 'package:calloud/features/call_logs/helpers/day_sections.dart';

void main() {
  // Wednesday 16 December 2026, late evening.
  final now = DateTime(2026, 12, 16, 22, 30);

  group('DaySections.label', () {
    test('today and yesterday by name', () {
      expect(DaySections.label(DateTime(2026, 12, 16, 0, 5), now: now), AppStrings.today);
      expect(DaySections.label(DateTime(2026, 12, 15, 23, 59), now: now), AppStrings.yesterday);
    });

    test('the weekday for the last week, then the date', () {
      expect(DaySections.label(DateTime(2026, 12, 14, 9), now: now), 'Monday');
      expect(DaySections.label(DateTime(2026, 12, 2, 9), now: now), 'Wed, 2 Dec');
      expect(DaySections.label(DateTime(2025, 11, 30, 9), now: now), '30 Nov 2025');
    });

    test('a time slightly in the future (phone clock change) still counts as today', () {
      expect(DaySections.label(DateTime(2026, 12, 17, 1), now: now), AppStrings.today);
    });
  });

  test('build puts one heading before the first item of each day', () {
    final dates = [DateTime(2026, 12, 16, 10), DateTime(2026, 12, 16, 8), DateTime(2026, 12, 15, 20)];
    final rows = DaySections.build(dates, (d) => d, now: now);
    expect(rows.map((r) => r.isHeading ? r.heading : 'call').toList(), [
      AppStrings.today,
      'call',
      'call',
      AppStrings.yesterday,
      'call',
    ]);
  });
}
