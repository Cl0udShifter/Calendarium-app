import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/domain/brazil_dates_engine.dart';
import 'package:calendarium_app/core/domain/recurrence_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Reminder _makeReminder({
  String id = 'r1',
  String title = 'Conta',
  String? notes,
  required LocalDate date,
  LocalTime? time,
  RecurrenceRule recurrence = RecurrenceRule.none,
  ReminderColorToken color = ReminderColorToken.sky,
  bool isCompleted = false,
  LocalDate? lastCompletedOccurrenceDate,
}) {
  final now = DateTime.utc(2026, 1, 1);
  return Reminder(
    id: id,
    title: title,
    notes: notes,
    date: date,
    time: time,
    recurrence: recurrence,
    color: color,
    isCompleted: isCompleted,
    lastCompletedOccurrenceDate: lastCompletedOccurrenceDate,
    createdAtUtc: now,
    updatedAtUtc: now,
  );
}

void main() {
  group('RecurrenceEngine - edge cases', () {
    test('monthly day-31 clamps without losing day 31 in later months', () {
      final reminder = _makeReminder(
        date: LocalDate(2026, 1, 31),
        recurrence: RecurrenceRule.monthly,
      );

      final occurrences2026 = RecurrenceEngine.occurrencesInRange(
        reminder,
        LocalDate(2026, 1, 1),
        LocalDate(2026, 5, 31),
      );
      expect(occurrences2026, <LocalDate>[
        LocalDate(2026, 1, 31),
        LocalDate(2026, 2, 28),
        LocalDate(2026, 3, 31),
        LocalDate(2026, 4, 30),
        LocalDate(2026, 5, 31),
      ]);

      final leap2028 = RecurrenceEngine.occurrencesInRange(
        reminder,
        LocalDate(2028, 2, 1),
        LocalDate(2028, 3, 31),
      );
      expect(leap2028, <LocalDate>[
        LocalDate(2028, 2, 29),
        LocalDate(2028, 3, 31),
      ]);
    });

    test('yearly Feb 29 clamps to Feb 28 in non-leap years and returns to 29',
        () {
      final reminder = _makeReminder(
        date: LocalDate(2024, 2, 29),
        recurrence: RecurrenceRule.yearly,
      );

      final occurrences = RecurrenceEngine.occurrencesInRange(
        reminder,
        LocalDate(2024, 1, 1),
        LocalDate(2028, 12, 31),
      );
      expect(occurrences, <LocalDate>[
        LocalDate(2024, 2, 29),
        LocalDate(2025, 2, 28),
        LocalDate(2026, 2, 28),
        LocalDate(2027, 2, 28),
        LocalDate(2028, 2, 29),
      ]);
    });

    test('weekly and daily recurrence start on anchor and advance cleanly', () {
      final weekly = _makeReminder(
        date: LocalDate(2026, 3, 2),
        recurrence: RecurrenceRule.weekly,
      );
      expect(
        RecurrenceEngine.occurrencesInRange(
          weekly,
          LocalDate(2026, 3, 1),
          LocalDate(2026, 3, 20),
        ),
        <LocalDate>[
          LocalDate(2026, 3, 2),
          LocalDate(2026, 3, 9),
          LocalDate(2026, 3, 16),
        ],
      );
    });

    test('recurring completion only marks occurrences up to lastCompletedDate',
        () {
      final recurring = _makeReminder(
        date: LocalDate(2026, 1, 31),
        recurrence: RecurrenceRule.monthly,
        lastCompletedOccurrenceDate: LocalDate(2026, 2, 28),
      );

      expect(
        RecurrenceEngine.isOccurrenceCompleted(
          recurring,
          LocalDate(2026, 1, 31),
        ),
        isTrue,
      );
      expect(
        RecurrenceEngine.isOccurrenceCompleted(
          recurring,
          LocalDate(2026, 2, 28),
        ),
        isTrue,
      );
      expect(
        RecurrenceEngine.isOccurrenceCompleted(
          recurring,
          LocalDate(2026, 3, 31),
        ),
        isFalse,
      );
    });
  });

  group('RecurrenceEngine - Timeline sorting, search and month summary', () {
    test('sorts auto dates first, then all-day, then timed, then pt-BR title',
        () {
      final date = LocalDate(2026, 12, 25);
      final brazilDates = BrazilDatesEngine().getDatesInRange(date, date);

      final reminders = <Reminder>[
        _makeReminder(
          id: 'timed-late',
          title: 'Ceia',
          date: date,
          time: LocalTime(20, 0),
        ),
        _makeReminder(
          id: 'timed-early',
          title: 'Almoço',
          date: date,
          time: LocalTime(12, 30),
        ),
        _makeReminder(
          id: 'all-day-b',
          title: 'Bolo',
          date: date,
        ),
        _makeReminder(
          id: 'all-day-a',
          title: 'Água',
          date: date,
        ),
      ];

      final timeline = RecurrenceEngine.buildTimeline(
        reminders: reminders,
        autoDates: brazilDates,
        filter: TimelineFilter(fromDate: date, toDate: date),
      );

      expect(
        timeline.map((item) => item.title).toList(),
        <String>['Natal', 'Água', 'Bolo', 'Almoço', 'Ceia'],
      );
    });

    test('searchQuery matches case-insensitive and accent-insensitive', () {
      final date = LocalDate(2026, 5, 10);
      final brazilDates = BrazilDatesEngine().getDatesInRange(date, date);
      final reminders = <Reminder>[
        _makeReminder(
          id: 'r1',
          title: 'Comprar coração de chocolate',
          date: date,
        ),
      ];

      final timeline = RecurrenceEngine.buildTimeline(
        reminders: reminders,
        autoDates: brazilDates,
        filter: TimelineFilter(
          fromDate: date,
          toDate: date,
          searchQuery: 'maes',
        ),
      );
      expect(timeline.length, 1);
      expect(timeline.first.title, 'Dia das Mães');

      final remTimeline = RecurrenceEngine.buildTimeline(
        reminders: reminders,
        autoDates: brazilDates,
        filter: TimelineFilter(
          fromDate: date,
          toDate: date,
          searchQuery: 'CORACAO',
        ),
      );
      expect(remTimeline.length, 1);
      expect(remTimeline.first.sourceReminderId, 'r1');
    });

    test('buildMonthSummary caps distinct colors at 3 and marks holiday flags',
        () {
      final date = LocalDate(2026, 10, 12);
      final autoDates = BrazilDatesEngine().getDatesInRange(
        LocalDate(2026, 10, 1),
        LocalDate(2026, 10, 31),
      );
      final reminders = <Reminder>[
        _makeReminder(id: '1', date: date, color: ReminderColorToken.coral),
        _makeReminder(id: '2', date: date, color: ReminderColorToken.coral),
        _makeReminder(id: '3', date: date, color: ReminderColorToken.sage),
        _makeReminder(id: '4', date: date, color: ReminderColorToken.amber),
        _makeReminder(id: '5', date: date, color: ReminderColorToken.indigo),
      ];

      final summary = RecurrenceEngine.buildMonthSummary(
        year: 2026,
        month: 10,
        reminders: reminders,
        autoDates: autoDates,
      );

      final oct12 = summary.days[date];
      expect(oct12, isNotNull);
      expect(oct12!.reminderCount, 5);
      expect(oct12.pendingReminderCount, 5);
      expect(oct12.completedReminderCount, 0);
      expect(oct12.reminderColors.length, 3);
      expect(oct12.reminderMarkers.length, 3);
      expect(oct12.hasNationalHoliday, isTrue);
      expect(oct12.hasCommemorativeDate, isTrue);
    });

    test(
        'buildMonthSummary separates pending vs completed markers with pending first',
        () {
      final date = LocalDate(2026, 11, 27);
      final reminders = <Reminder>[
        _makeReminder(
          id: 'done-1',
          date: date,
          color: ReminderColorToken.coral,
          isCompleted: true,
        ),
        _makeReminder(
          id: 'pending-1',
          date: date,
          color: ReminderColorToken.sky,
          isCompleted: false,
        ),
        _makeReminder(
          id: 'done-2',
          date: date,
          color: ReminderColorToken.sage,
          isCompleted: true,
        ),
      ];

      final summary = RecurrenceEngine.buildMonthSummary(
        year: 2026,
        month: 11,
        reminders: reminders,
        autoDates: const <AutoBrazilDate>[],
      );

      final nov27 = summary.days[date]!;
      expect(nov27.reminderCount, 3);
      expect(nov27.pendingReminderCount, 1);
      expect(nov27.completedReminderCount, 2);
      expect(nov27.reminderMarkers, const <CalendarDayMarker>[
        CalendarDayMarker(color: ReminderColorToken.sky, isCompleted: false),
        CalendarDayMarker(color: ReminderColorToken.coral, isCompleted: true),
        CalendarDayMarker(color: ReminderColorToken.sage, isCompleted: true),
      ]);
    });
  });
}
