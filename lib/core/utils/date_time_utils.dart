import 'package:intl/intl.dart';

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

DateTime startOfDay(DateTime value) => DateTime(value.year, value.month, value.day);

DateTime endOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day, 23, 59, 59, 999, 999);

bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isDateInRangeInclusive(DateTime value, DateTime start, DateTime end) {
  final normalizedValue = dateOnly(value);
  final normalizedStart = dateOnly(start);
  final normalizedEnd = dateOnly(end);
  return !normalizedValue.isBefore(normalizedStart) &&
      !normalizedValue.isAfter(normalizedEnd);
}

DateTime combineDateAndTime(DateTime date, DateTime timeSource) {
  return DateTime(
    date.year,
    date.month,
    date.day,
    timeSource.hour,
    timeSource.minute,
    timeSource.second,
    timeSource.millisecond,
    timeSource.microsecond,
  );
}

String formatFullDate(DateTime date) => DateFormat('EEE, MMM d, yyyy').format(date);

String formatShortDate(DateTime date) => DateFormat('MMM d').format(date);

String formatMonthDay(DateTime date) => DateFormat('MMMM d').format(date);

String formatWeekdayMonthDay(DateTime date) => DateFormat('EEEE, MMM d').format(date);

String formatMonthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

String formatTime(DateTime? dateTime) =>
    dateTime == null ? 'No time' : DateFormat('hh:mm a').format(dateTime);
