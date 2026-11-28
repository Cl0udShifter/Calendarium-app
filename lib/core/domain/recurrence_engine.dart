import 'dart:math' as math;

import 'enums.dart';
import 'local_date.dart';
import 'models.dart';

abstract final class RecurrenceEngine {
  static List<LocalDate> occurrencesInRange(
    Reminder reminder,
    LocalDate from,
    LocalDate to,
  ) {
    if (to < from || to < reminder.date) {
      return const <LocalDate>[];
    }

    switch (reminder.recurrence) {
      case RecurrenceRule.none:
        if (reminder.date >= from && reminder.date <= to) {
          return <LocalDate>[reminder.date];
        }
        return const <LocalDate>[];

      case RecurrenceRule.daily:
        final results = <LocalDate>[];
        var cursor = reminder.date >= from ? reminder.date : from;
        while (cursor <= to) {
          results.add(cursor);
          if (cursor.year == LocalDate.maxYear &&
              cursor.month == 12 &&
              cursor.day == 31) {
            break;
          }
          cursor = cursor.addDays(1);
        }
        return results;

      case RecurrenceRule.weekly:
        final results = <LocalDate>[];
        var cursor = reminder.date;
        if (cursor < from) {
          final diffDays = from.daysSince(cursor);
          final weeksToJump = (diffDays + 6) ~/ 7;
          cursor = cursor.addDays(weeksToJump * 7);
        }
        while (cursor <= to) {
          results.add(cursor);
          if (cursor.year == LocalDate.maxYear &&
              cursor.month == 12 &&
              cursor.day > 24) {
            break;
          }
          cursor = cursor.addDays(7);
        }
        return results;

      case RecurrenceRule.monthly:
        final results = <LocalDate>[];
        final anchorDay = reminder.date.day;
        var year = reminder.date.year;
        var month = reminder.date.month;

        final startMonthIndex = year * 12 + (month - 1);
        final fromMonthIndex = from.year * 12 + (from.month - 1);
        if (fromMonthIndex > startMonthIndex) {
          year = from.year;
          month = from.month;
        }

        final endMonthIndex = to.year * 12 + (to.month - 1);
        var currentIndex = year * 12 + (month - 1);
        while (currentIndex <= endMonthIndex) {
          final y = currentIndex ~/ 12;
          final m = (currentIndex % 12) + 1;
          if (y > LocalDate.maxYear) break;
          final clampedDay = math.min(anchorDay, LocalDate.daysInMonth(y, m));
          final candidate = LocalDate(y, m, clampedDay);
          if (candidate >= reminder.date &&
              candidate >= from &&
              candidate <= to) {
            results.add(candidate);
          }
          currentIndex++;
        }
        return results;

      case RecurrenceRule.yearly:
        final results = <LocalDate>[];
        final startYear = math.max(reminder.date.year, from.year);
        final endYear = math.min(to.year, LocalDate.maxYear);
        for (var y = startYear; y <= endYear; y++) {
          final clampedDay = math.min(
            reminder.date.day,
            LocalDate.daysInMonth(y, reminder.date.month),
          );
          final candidate = LocalDate(y, reminder.date.month, clampedDay);
          if (candidate >= reminder.date &&
              candidate >= from &&
              candidate <= to) {
            results.add(candidate);
          }
        }
        return results;
    }
  }

  static LocalDate? nextOccurrenceOnOrAfter(
    Reminder reminder,
    LocalDate onOrAfter,
  ) {
    final effectiveStart =
        reminder.date >= onOrAfter ? reminder.date : onOrAfter;

    switch (reminder.recurrence) {
      case RecurrenceRule.none:
        return reminder.date >= onOrAfter ? reminder.date : null;

      case RecurrenceRule.daily:
        return effectiveStart;

      case RecurrenceRule.weekly:
        if (reminder.date >= onOrAfter) return reminder.date;
        final diffDays = onOrAfter.daysSince(reminder.date);
        final weeks = (diffDays + 6) ~/ 7;
        return reminder.date.addDays(weeks * 7);

      case RecurrenceRule.monthly:
        var year = effectiveStart.year;
        var month = effectiveStart.month;
        for (var i = 0; i < 2; i++) {
          if (year > LocalDate.maxYear) return null;
          final day = math.min(
            reminder.date.day,
            LocalDate.daysInMonth(year, month),
          );
          final candidate = LocalDate(year, month, day);
          if (candidate >= onOrAfter && candidate >= reminder.date) {
            return candidate;
          }
          month++;
          if (month > 12) {
            month = 1;
            year++;
          }
        }
        return null;

      case RecurrenceRule.yearly:
        var year = effectiveStart.year;
        for (var i = 0; i < 2; i++) {
          if (year > LocalDate.maxYear) return null;
          final day = math.min(
            reminder.date.day,
            LocalDate.daysInMonth(year, reminder.date.month),
          );
          final candidate = LocalDate(year, reminder.date.month, day);
          if (candidate >= onOrAfter && candidate >= reminder.date) {
            return candidate;
          }
          year++;
        }
        return null;
    }
  }

  static bool isOccurrenceCompleted(
    Reminder reminder,
    LocalDate occurrenceDate,
  ) {
    if (!reminder.isRecurring) {
      return reminder.isCompleted;
    }
    final lastCompleted = reminder.lastCompletedOccurrenceDate;
    if (lastCompleted == null) return false;
    return lastCompleted >= occurrenceDate;
  }

  static List<TimelineOccurrence> buildTimeline({
    required List<Reminder> reminders,
    required List<AutoBrazilDate> autoDates,
    required TimelineFilter filter,
  }) {
    if (filter.toDate < filter.fromDate) {
      return const <TimelineOccurrence>[];
    }

    final normalizedQuery = _normalizeForSearch(filter.searchQuery);
    final items = <TimelineOccurrence>[];

    if (filter.includeAutoBrazilDates) {
      for (final autoDate in autoDates) {
        if (autoDate.date < filter.fromDate || autoDate.date > filter.toDate) {
          continue;
        }
        if (normalizedQuery != null &&
            !_matchesQuery(
              normalizedQuery,
              autoDate.title,
              autoDate.description,
            )) {
          continue;
        }
        items.add(
          TimelineOccurrence(
            occurrenceId: autoDate.id,
            kind: TimelineItemKind.autoBrazilDate,
            date: autoDate.date,
            title: autoDate.title,
            subtitle: autoDate.description,
            autoCategory: autoDate.category,
            isCompleted: false,
            isRecurring: false,
          ),
        );
      }
    }

    if (filter.includeUserReminders) {
      for (final reminder in reminders) {
        if (normalizedQuery != null &&
            !_matchesQuery(normalizedQuery, reminder.title, reminder.notes)) {
          continue;
        }
        final dates = occurrencesInRange(
          reminder,
          filter.fromDate,
          filter.toDate,
        );
        for (final occurrenceDate in dates) {
          final completed = isOccurrenceCompleted(reminder, occurrenceDate);
          if (!filter.includeCompleted && completed) continue;
          items.add(
            TimelineOccurrence(
              occurrenceId:
                  'rem:${reminder.id}:${occurrenceDate.toIsoString()}',
              kind: TimelineItemKind.userReminder,
              date: occurrenceDate,
              time: reminder.time,
              title: reminder.title,
              subtitle: reminder.notes,
              color: reminder.color,
              isCompleted: completed,
              isRecurring: reminder.isRecurring,
              sourceReminderId: reminder.id,
            ),
          );
        }
      }
    }

    items.sort(compareTimelineOccurrences);
    return items;
  }

  static int compareTimelineOccurrences(
    TimelineOccurrence a,
    TimelineOccurrence b,
  ) {
    final dateCmp = a.date.compareTo(b.date);
    if (dateCmp != 0) return dateCmp;

    // Datas automaticas sempre no topo do dia.
    if (a.kind != b.kind) {
      return a.kind == TimelineItemKind.autoBrazilDate ? -1 : 1;
    }

    // Entre lembretes: dia inteiro primeiro, depois horario ascendente.
    if (a.kind == TimelineItemKind.userReminder) {
      final aTime = a.time;
      final bTime = b.time;
      if (aTime == null && bTime != null) return -1;
      if (aTime != null && bTime == null) return 1;
      if (aTime != null && bTime != null) {
        final timeCmp = aTime.compareTo(bTime);
        if (timeCmp != 0) return timeCmp;
      }
    }

    final titleCmp =
        _normalizePtBrSort(a.title).compareTo(_normalizePtBrSort(b.title));
    if (titleCmp != 0) return titleCmp;
    return a.occurrenceId.compareTo(b.occurrenceId);
  }

  static CalendarMonthData buildMonthSummary({
    required int year,
    required int month,
    required List<Reminder> reminders,
    required List<AutoBrazilDate> autoDates,
  }) {
    final firstDay = LocalDate(year, month, 1);
    final lastDay = LocalDate(year, month, LocalDate.daysInMonth(year, month));

    final colorsByDay = <LocalDate, List<ReminderColorToken>>{};
    final pendingMarkersByDay = <LocalDate, List<CalendarDayMarker>>{};
    final completedMarkersByDay = <LocalDate, List<CalendarDayMarker>>{};
    final countByDay = <LocalDate, int>{};
    final pendingCountByDay = <LocalDate, int>{};
    final completedCountByDay = <LocalDate, int>{};
    final nationalHolidayDays = <LocalDate>{};
    final optionalPointDays = <LocalDate>{};
    final commemorativeDays = <LocalDate>{};

    for (final autoDate in autoDates) {
      if (autoDate.date < firstDay || autoDate.date > lastDay) continue;
      switch (autoDate.category) {
        case AutoDateCategory.nationalHoliday:
          nationalHolidayDays.add(autoDate.date);
        case AutoDateCategory.optionalPoint:
          optionalPointDays.add(autoDate.date);
        case AutoDateCategory.commemorative:
          commemorativeDays.add(autoDate.date);
      }
    }

    for (final reminder in reminders) {
      final dates = occurrencesInRange(reminder, firstDay, lastDay);
      for (final day in dates) {
        countByDay[day] = (countByDay[day] ?? 0) + 1;
        final completed = isOccurrenceCompleted(reminder, day);
        if (completed) {
          completedCountByDay[day] = (completedCountByDay[day] ?? 0) + 1;
          final completedMarkers = completedMarkersByDay.putIfAbsent(
            day,
            () => <CalendarDayMarker>[],
          );
          if (completedMarkers.length < 3) {
            completedMarkers.add(
              CalendarDayMarker(color: reminder.color, isCompleted: true),
            );
          }
        } else {
          pendingCountByDay[day] = (pendingCountByDay[day] ?? 0) + 1;
          final pendingMarkers = pendingMarkersByDay.putIfAbsent(
            day,
            () => <CalendarDayMarker>[],
          );
          if (pendingMarkers.length < 3) {
            pendingMarkers.add(
              CalendarDayMarker(color: reminder.color, isCompleted: false),
            );
          }
        }
        final colors =
            colorsByDay.putIfAbsent(day, () => <ReminderColorToken>[]);
        if (colors.length < 3 && !colors.contains(reminder.color)) {
          colors.add(reminder.color);
        }
      }
    }

    final activeDays = <LocalDate>{
      ...countByDay.keys,
      ...nationalHolidayDays,
      ...optionalPointDays,
      ...commemorativeDays,
    };

    final days = <LocalDate, CalendarDaySummary>{};
    for (final day in activeDays) {
      final pending = pendingMarkersByDay[day] ?? const <CalendarDayMarker>[];
      final completed =
          completedMarkersByDay[day] ?? const <CalendarDayMarker>[];
      final combinedMarkers = <CalendarDayMarker>[
        ...pending,
        ...completed,
      ].take(3).toList();
      days[day] = CalendarDaySummary(
        date: day,
        reminderColors: List<ReminderColorToken>.unmodifiable(
          colorsByDay[day] ?? const <ReminderColorToken>[],
        ),
        reminderMarkers: List<CalendarDayMarker>.unmodifiable(combinedMarkers),
        reminderCount: countByDay[day] ?? 0,
        pendingReminderCount: pendingCountByDay[day] ?? 0,
        completedReminderCount: completedCountByDay[day] ?? 0,
        hasNationalHoliday: nationalHolidayDays.contains(day),
        hasOptionalPoint: optionalPointDays.contains(day),
        hasCommemorativeDate: commemorativeDays.contains(day),
      );
    }

    return CalendarMonthData(
      year: year,
      month: month,
      days: Map<LocalDate, CalendarDaySummary>.unmodifiable(days),
    );
  }

  static String? _normalizeForSearch(String? query) {
    final trimmed = query?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _normalizePtBrSort(trimmed);
  }

  static bool _matchesQuery(
    String normalizedQuery,
    String title,
    String? subtitle,
  ) {
    if (_normalizePtBrSort(title).contains(normalizedQuery)) return true;
    if (subtitle != null &&
        _normalizePtBrSort(subtitle).contains(normalizedQuery)) {
      return true;
    }
    return false;
  }

  static String _normalizePtBrSort(String input) {
    const replacements = <String, String>{
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    final lower = input.toLowerCase();
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(replacements[ch] ?? ch);
    }
    return buffer.toString();
  }
}
