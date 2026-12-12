/// Real-calendar date helpers in Indonesian without hardcoded dates.
class AppDateUtils {
  AppDateUtils._();

  static const List<String> shortDays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> fullDays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Returns a date-only [DateTime] (midnight local).
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Returns today's date (midnight local).
  static DateTime today() => dateOnly(DateTime.now());

  /// Canonical storage key `YYYY-MM-DD`.
  static String toKey(DateTime date) {
    final d = dateOnly(date);
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns the 7 days (Monday..Sunday) of the week containing [anchor].
  static List<DateTime> weekDaysFor(DateTime anchor) {
    final normalized = dateOnly(anchor);
    final monday = normalized.subtract(Duration(days: normalized.weekday - 1));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  static String shortDayName(DateTime date) => shortDays[date.weekday - 1];

  static String fullDayName(DateTime date) => fullDays[date.weekday - 1];

  static String monthName(DateTime date) => months[date.month - 1];

  /// Example: `Jumat, 27 November 2026`
  static String formatFullDate(DateTime date) {
    return '${fullDayName(date)}, ${date.day} ${monthName(date)} ${date.year}';
  }

  /// Example: `27 November`
  static String formatDayMonth(DateTime date) {
    return '${date.day} ${monthName(date)}';
  }

  /// Example: `Jumat, 27 November`
  static String formatDayAndMonth(DateTime date) {
    return '${fullDayName(date)}, ${date.day} ${monthName(date)}';
  }

  /// Formats integer with thousand dot separator, e.g., 1250 -> `1.250`.
  static String formatNumber(int value) {
    final str = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }
}
