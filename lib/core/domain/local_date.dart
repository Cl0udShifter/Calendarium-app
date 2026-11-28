final class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day) {
    if (!isValidDate(year, month, day)) {
      throw ArgumentError(
        'Invalid LocalDate($year, $month, $day). '
        'Year must be in $minYear..$maxYear and day valid for month.',
      );
    }
  }

  static const int minYear = 1900;
  static const int maxYear = 2199;
  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  static bool isLeapYear(int year) {
    if (year % 4 != 0) return false;
    if (year % 100 != 0) return true;
    return year % 400 == 0;
  }

  static int daysInMonth(int year, int month) {
    switch (month) {
      case 1:
      case 3:
      case 5:
      case 7:
      case 8:
      case 10:
      case 12:
        return 31;
      case 4:
      case 6:
      case 9:
      case 11:
        return 30;
      case 2:
        return isLeapYear(year) ? 29 : 28;
      default:
        throw ArgumentError.value(month, 'month', 'Month must be in 1..12');
    }
  }

  static bool isValidDate(int year, int month, int day) {
    if (year < minYear || year > maxYear) return false;
    if (month < 1 || month > 12) return false;
    return day >= 1 && day <= daysInMonth(year, month);
  }

  static LocalDate fromDateTime(DateTime dateTime) {
    return LocalDate(dateTime.year, dateTime.month, dateTime.day);
  }

  static LocalDate? tryParse(String iso) {
    final match = _isoPattern.firstMatch(iso);
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    if (!isValidDate(y, m, d)) return null;
    return LocalDate(y, m, d);
  }

  static LocalDate parse(String iso) {
    final parsed = tryParse(iso);
    if (parsed == null) {
      throw FormatException('Invalid ISO LocalDate: "$iso"');
    }
    return parsed;
  }

  /// ISO weekday: 1 = Monday .. 7 = Sunday.
  int get weekday => DateTime.utc(year, month, day).weekday;

  LocalDate addDays(int days) {
    final shifted = DateTime.utc(year, month, day).add(Duration(days: days));
    return LocalDate(shifted.year, shifted.month, shifted.day);
  }

  int daysSince(LocalDate other) {
    final a = DateTime.utc(year, month, day);
    final b = DateTime.utc(other.year, other.month, other.day);
    return a.difference(b).inDays;
  }

  String toIsoString() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  int compareTo(LocalDate other) {
    final yearDiff = year.compareTo(other.year);
    if (yearDiff != 0) return yearDiff;
    final monthDiff = month.compareTo(other.month);
    if (monthDiff != 0) return monthDiff;
    return day.compareTo(other.day);
  }

  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator <=(LocalDate other) => compareTo(other) <= 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is LocalDate &&
            other.year == year &&
            other.month == month &&
            other.day == day);
  }

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIsoString();
}
