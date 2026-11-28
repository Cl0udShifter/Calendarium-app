import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/domain/reminder_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalDate', () {
    test('validates leap years and days in month', () {
      expect(LocalDate.isLeapYear(2000), isTrue);
      expect(LocalDate.isLeapYear(2024), isTrue);
      expect(LocalDate.isLeapYear(2028), isTrue);
      expect(LocalDate.isLeapYear(1900), isFalse);
      expect(LocalDate.isLeapYear(2026), isFalse);
      expect(LocalDate.isLeapYear(2100), isFalse);

      expect(LocalDate.daysInMonth(2024, 2), 29);
      expect(LocalDate.daysInMonth(2026, 2), 28);
      expect(LocalDate.daysInMonth(2026, 4), 30);
      expect(LocalDate.daysInMonth(2026, 12), 31);
    });

    test('parses and formats ISO dates strictly', () {
      final date = LocalDate.parse('2026-11-27');
      expect(date.year, 2026);
      expect(date.month, 11);
      expect(date.day, 27);
      expect(date.toIsoString(), '2026-11-27');

      expect(LocalDate.tryParse('2026-02-29'), isNull);
      expect(LocalDate.tryParse('2024-02-29'), LocalDate(2024, 2, 29));
      expect(LocalDate.tryParse('26-11-27'), isNull);
      expect(LocalDate.tryParse('1899-12-31'), isNull);
      expect(LocalDate.tryParse('2200-01-01'), isNull);
    });

    test('adds days accurately across month, year and leap boundaries', () {
      expect(LocalDate(2024, 2, 28).addDays(1), LocalDate(2024, 2, 29));
      expect(LocalDate(2024, 2, 29).addDays(1), LocalDate(2024, 3, 1));
      expect(LocalDate(2026, 2, 28).addDays(1), LocalDate(2026, 3, 1));
      expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2026, 1, 1).addDays(-1), LocalDate(2025, 12, 31));
    });
  });

  group('LocalTime', () {
    test('parses, validates and compares times', () {
      expect(LocalTime.defaultAllDay, LocalTime(9, 0));
      expect(LocalTime.parse('09:05').toIsoString(), '09:05');
      expect(LocalTime.tryParse('24:00'), isNull);
      expect(LocalTime.tryParse('12:60'), isNull);
      expect(LocalTime.tryParse('9:00'), isNull);
      expect(LocalTime(8, 30).compareTo(LocalTime(9, 0)), lessThan(0));
    });
  });

  group('ReminderValidator', () {
    test('rejects empty title, too long title and too long notes', () {
      final emptyRes = ReminderValidator.validateText(title: '   ');
      expect(emptyRes.failureOrNull, isA<ValidationFailure>());
      expect(emptyRes.failureOrNull?.code, CoreErrorCode.emptyTitle);

      final longTitle = 'a' * 121;
      final longTitleRes = ReminderValidator.validateText(title: longTitle);
      expect(longTitleRes.failureOrNull?.code, CoreErrorCode.titleTooLong);

      final longNotes = 'n' * 501;
      final longNotesRes = ReminderValidator.validateText(
        title: 'Valido',
        notes: longNotes,
      );
      expect(longNotesRes.failureOrNull?.code, CoreErrorCode.notesTooLong);
    });

    test('trims title and normalizes blank notes to null', () {
      final res = ReminderValidator.validateText(
        title: '  Pagar luz  ',
        notes: '   ',
      );
      expect(res.isOk, isTrue);
      expect(res.valueOrNull?.title, 'Pagar luz');
      expect(res.valueOrNull?.notes, isNull);
    });
  });
}
