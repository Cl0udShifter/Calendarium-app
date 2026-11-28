import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/data/backup_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BackupCodec', () {
    test('round-trips settings and reminders with full fidelity', () {
      final bundle = BackupBundle(
        schemaVersion: BackupBundle.currentSchemaVersion,
        exportedAtUtc: DateTime.utc(2026, 11, 27, 23, 30),
        appVersion: '0.1.0',
        settings: AppSettings(
          defaultAllDayNotifyTime: LocalTime(8, 15),
          weekStartsOnMonday: true,
          showNationalHolidays: true,
          showOptionalPoints: false,
          showCommemorativeDates: true,
          notifyOnBrazilHolidays: true,
          autoCheckUpdatesOnLaunch: false,
          skippedReleaseTag: 'v0.2.0',
          themeMode: AppThemeMode.dark,
        ),
        reminders: <Reminder>[
          Reminder(
            id: 'rem-1',
            title: 'Aluguel',
            notes: 'Transferir via PIX',
            date: LocalDate(2026, 1, 31),
            time: LocalTime(10, 0),
            recurrence: RecurrenceRule.monthly,
            color: ReminderColorToken.coral,
            notificationsEnabled: true,
            isCompleted: false,
            lastCompletedOccurrenceDate: LocalDate(2026, 2, 28),
            createdAtUtc: DateTime.utc(2026, 1, 1, 12),
            updatedAtUtc: DateTime.utc(2026, 2, 28, 15),
          ),
          Reminder(
            id: 'rem-2',
            title: 'Aniversario',
            date: LocalDate(2026, 7, 14),
            recurrence: RecurrenceRule.yearly,
            color: ReminderColorToken.plum,
            notificationsEnabled: false,
            isCompleted: false,
            createdAtUtc: DateTime.utc(2026, 1, 2, 8),
            updatedAtUtc: DateTime.utc(2026, 1, 2, 8),
          ),
        ],
      );

      final encoded = BackupCodec.encode(bundle);
      final decoded = BackupCodec.decode(encoded);

      expect(decoded.isOk, isTrue);
      final parsed = decoded.valueOrNull!;
      expect(parsed.schemaVersion, 1);
      expect(parsed.appVersion, '0.1.0');
      expect(parsed.settings, bundle.settings);
      expect(parsed.reminders, bundle.reminders);
    });

    test('returns INVALID_JSON on malformed payload', () {
      final res = BackupCodec.decode('{not valid json');
      expect(res.failureOrNull, isA<BackupFailure>());
      expect(res.failureOrNull?.code, CoreErrorCode.invalidJson);
    });

    test('returns UNSUPPORTED_SCHEMA_VERSION on unknown schema', () {
      const payload = '''
      {
        "schemaVersion": 99,
        "exportedAtUtc": "2026-11-27T00:00:00Z",
        "appVersion": "2.0.0",
        "settings": {},
        "reminders": []
      }
      ''';
      final res = BackupCodec.decode(payload);
      expect(res.failureOrNull, isA<BackupFailure>());
      expect(res.failureOrNull?.code, CoreErrorCode.unsupportedSchemaVersion);
    });

    test('rejects reminder with invalid date inside backup JSON', () {
      const payload = '''
      {
        "schemaVersion": 1,
        "exportedAtUtc": "2026-11-27T00:00:00Z",
        "appVersion": "0.1.0",
        "settings": {
          "defaultAllDayNotifyTime": "09:00",
          "weekStartsOnMonday": false,
          "showNationalHolidays": true,
          "showOptionalPoints": true,
          "showCommemorativeDates": true,
          "notifyOnBrazilHolidays": false,
          "autoCheckUpdatesOnLaunch": true,
          "skippedReleaseTag": null
        },
        "reminders": [
          {
            "id": "r1",
            "title": "Teste",
            "notes": null,
            "date": "2026-02-30",
            "time": null,
            "recurrence": "none",
            "color": "sky",
            "notificationsEnabled": true,
            "isCompleted": false,
            "lastCompletedOccurrenceDate": null,
            "createdAtUtc": "2026-01-01T00:00:00Z",
            "updatedAtUtc": "2026-01-01T00:00:00Z"
          }
        ]
      }
      ''';
      final res = BackupCodec.decode(payload);
      expect(res.failureOrNull?.code, CoreErrorCode.invalidJson);
    });

    test('defaults missing themeMode in older v1 backups to system', () {
      const legacyPayload = '''
      {
        "schemaVersion": 1,
        "exportedAtUtc": "2026-11-27T00:00:00Z",
        "appVersion": "0.1.0",
        "settings": {
          "defaultAllDayNotifyTime": "09:00",
          "weekStartsOnMonday": false,
          "showNationalHolidays": true,
          "showOptionalPoints": true,
          "showCommemorativeDates": true,
          "notifyOnBrazilHolidays": false,
          "autoCheckUpdatesOnLaunch": true,
          "skippedReleaseTag": null
        },
        "reminders": []
      }
      ''';
      final res = BackupCodec.decode(legacyPayload);
      expect(res.isOk, isTrue);
      expect(res.valueOrNull!.settings.themeMode, AppThemeMode.system);
    });
  });
}
