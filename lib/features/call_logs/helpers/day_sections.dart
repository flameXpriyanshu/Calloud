import 'package:intl/intl.dart';

import '../../../core/constants/app_strings.dart';

/// One row of a list split by day: either a day heading ("Today") or one item.
class DayListRow<T> {
  const DayListRow.heading(String this.heading) : item = null;
  const DayListRow.item(T this.item) : heading = null;

  final String? heading;
  final T? item;

  bool get isHeading => heading != null;
}

/// Splits a newest-first list into days, with a heading before the first item of each day.
class DaySections {
  DaySections._();

  static List<DayListRow<T>> build<T>(List<T> items, DateTime Function(T item) dateOf, {DateTime? now}) {
    final rows = <DayListRow<T>>[];
    String? current;
    for (final item in items) {
      final heading = label(dateOf(item), now: now);
      if (heading != current) {
        rows.add(DayListRow<T>.heading(heading));
        current = heading;
      }
      rows.add(DayListRow<T>.item(item));
    }
    return rows;
  }

  /// "Today", "Yesterday", a weekday for this week ("Monday"), "Mon, 7 Dec" this year, else "7 Dec 2025".
  static String label(DateTime date, {DateTime? now}) {
    final today = _dayOnly(now ?? DateTime.now());
    final day = _dayOnly(date);
    final daysAgo = today.difference(day).inDays;
    if (daysAgo <= 0) return AppStrings.today;
    if (daysAgo == 1) return AppStrings.yesterday;
    if (daysAgo < 7) return DateFormat('EEEE').format(date);
    if (day.year == today.year) return DateFormat('EEE, d MMM').format(date);
    return DateFormat('d MMM yyyy').format(date);
  }

  // Noon avoids daylight-saving hours making two dates look 23 hours apart.
  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day, 12);
}
