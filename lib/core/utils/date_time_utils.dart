import 'package:intl/intl.dart';

import '../constants/app_strings.dart';

/// Helpers that turn dates and durations into friendly text.
class DateTimeUtils {
  DateTimeUtils._();

  /// "10:42 AM" today, "Yesterday" or "12 Mar" for older calls.
  static String friendlyDate(DateTime date, {DateTime? now}) {
    final today = _dayOnly(now ?? DateTime.now());
    final day = _dayOnly(date);
    final time = DateFormat.jm().format(date);
    if (day == today) return time;
    if (day == today.subtract(const Duration(days: 1))) return '${AppStrings.yesterday}, $time';
    if (day.year == today.year) return '${DateFormat('d MMM').format(date)}, $time';
    return DateFormat('d MMM yyyy').format(date);
  }

  /// "Today", "Yesterday", "12 Mar", or "12 Mar 2025" for another year.
  static String dayLabel(DateTime date, {DateTime? now}) {
    final today = _dayOnly(now ?? DateTime.now());
    final day = _dayOnly(date);
    if (day == today) return AppStrings.today;
    if (day == today.subtract(const Duration(days: 1))) return AppStrings.yesterday;
    if (day.year == today.year) return DateFormat('d MMM').format(date);
    return DateFormat('d MMM yyyy').format(date);
  }

  /// Short time like "10:42 AM".
  static String time(DateTime date) => DateFormat.jm().format(date);

  /// Call length like "2m 05s" or "45s".
  static String shortDuration(Duration d) {
    if (d.inSeconds <= 0) return '';
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${d.inSeconds}s';
  }

  /// Running call timer like "03:27" or "1:02:09".
  static String timer(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    return safe.inHours > 0 ? '${safe.inHours}:$minutes:$seconds' : '$minutes:$seconds';
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
