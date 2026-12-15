class TouchlineTime {
  static const durationJakarta = Duration(hours: 7);

  static DateTime calendarDate(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime selectedDate(DateTime value) =>
      calendarDate(value.toUtc().add(durationJakarta));

  static DateTime todayInJakarta([DateTime? now]) =>
      calendarDate(jakartaDate(now ?? DateTime.now()));

  static DateTime jakartaNow([DateTime? now]) {
    final source = now?.toUtc() ?? DateTime.now().toUtc();
    return source.add(durationJakarta);
  }

  static DateTime jakartaDate(DateTime utcValue) => utcValue.isUtc
      ? utcValue.add(durationJakarta)
      : utcValue.toUtc().add(durationJakarta);

  static bool isCalendarDate(DateTime utcValue, DateTime selected) {
    final jakarta = jakartaDate(utcValue);
    final target = calendarDate(selected);
    return jakarta.year == target.year &&
        jakarta.month == target.month &&
        jakarta.day == target.day;
  }

  static String datePart(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
