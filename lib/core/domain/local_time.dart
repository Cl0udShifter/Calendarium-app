final class LocalTime implements Comparable<LocalTime> {
  const LocalTime._(this.hour, this.minute);

  factory LocalTime(int hour, int minute) {
    if (!isValidTime(hour, minute)) {
      throw ArgumentError(
        'Invalid LocalTime($hour, $minute). '
        'Hour must be 0..23 and minute 0..59.',
      );
    }
    return LocalTime._(hour, minute);
  }

  static const LocalTime defaultAllDay = LocalTime._(9, 0);
  static final RegExp _isoPattern = RegExp(r'^(\d{2}):(\d{2})$');

  final int hour;
  final int minute;

  static bool isValidTime(int hour, int minute) {
    return hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59;
  }

  static LocalTime? tryParse(String iso) {
    final match = _isoPattern.firstMatch(iso);
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (!isValidTime(h, m)) return null;
    return LocalTime._(h, m);
  }

  static LocalTime parse(String iso) {
    final parsed = tryParse(iso);
    if (parsed == null) {
      throw FormatException('Invalid ISO LocalTime: "$iso"');
    }
    return parsed;
  }

  int get totalMinutes => hour * 60 + minute;

  String toIsoString() {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  int compareTo(LocalTime other) => totalMinutes.compareTo(other.totalMinutes);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is LocalTime && other.hour == hour && other.minute == minute);
  }

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => toIsoString();
}
