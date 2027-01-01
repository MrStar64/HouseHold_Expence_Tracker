import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat shortDateTime = DateFormat('dd MMM yyyy, hh:mm a');

  /// Formats a DateTime as UTC ISO-8601 string with 'Z' suffix.
  static String toUtcIso(DateTime dt) => dt.toUtc().toIso8601String();

  /// Parses an ISO-8601 string into a local DateTime.
  static DateTime parseToLocal(String iso) => DateTime.parse(iso).toLocal();

  /// Whole days elapsed since [start] (minimum 0).
  static int daysSince(DateTime start, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final currentDay = DateTime(current.year, current.month, current.day);
    final diff = currentDay.difference(startDay).inDays;
    return diff < 0 ? 0 : diff;
  }
}
