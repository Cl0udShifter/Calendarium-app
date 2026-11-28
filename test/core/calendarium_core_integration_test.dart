import 'dart:convert';

import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/data/app_database.dart';
import 'package:calendarium_app/core/data/drift_repositories.dart';
import 'package:calendarium_app/core/default_calendarium_core.dart';
import 'package:calendarium_app/core/domain/brazil_dates_engine.dart';
import 'package:calendarium_app/core/services/github_updater.dart';
import 'package:calendarium_app/core/services/notification_scheduler.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'github_updater_test.dart';
import 'notification_scheduler_test.dart';

void main() {
  late AppDatabase db;
  late FakeNotificationGateway notifGateway;
  late FakeTimezoneProvider tzProvider;
  late DateTime fakeNow;
  late DefaultCalendariumCore core;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notifGateway = FakeNotificationGateway();
    tzProvider = FakeTimezoneProvider('America/Sao_Paulo');
    fakeNow = DateTime.utc(2026, 1, 15, 11, 0); // 08:00 BRT

    final brazilDates = BrazilDatesEngine();
    final versionProvider = FakeVersionProvider('0.1.0');
    final mockHttp = MockClient((http.Request req) async {
      if (req.url.path.endsWith('/releases/latest')) {
        return http.Response(
          jsonEncode(<String, Object?>{
            'tag_name': 'v0.2.0',
            'body': 'Nova versao',
            'published_at': '2026-01-10T10:00:00Z',
            'html_url':
                'https://github.com/Cl0udShifter/Calendarium-app/releases/tag/v0.2.0',
            'assets': <Map<String, Object?>>[
              <String, Object?>{
                'name': 'calendarium-android-v0.2.0.apk',
                'size': 1024,
                'browser_download_url': 'https://example.com/app.apk',
              },
            ],
          }),
          200,
        );
      }
      return http.Response('not found', 404);
    });

    core = DefaultCalendariumCore(
      reminderRepository: DriftReminderRepository(db),
      settingsRepository: DriftSettingsRepository(db),
      notificationScheduler: NotificationScheduler(
        gateway: notifGateway,
        brazilDatesEngine: brazilDates,
        timezoneProvider: tzProvider,
        clock: () => fakeNow,
      ),
      updater: GitHubUpdater(
        httpClient: mockHttp,
        versionProvider: versionProvider,
        platformOverride: UpdatePlatform.android,
      ),
      brazilDatesEngine: brazilDates,
      versionProvider: versionProvider,
      clock: () => fakeNow,
      onDispose: db.close,
    );

    final initRes = await core.initialize();
    expect(initRes.isOk, isTrue);
  });

  tearDown(() async {
    await core.dispose();
  });

  test('CRUD, validation, not found and reactive month/day streams', () async {
    // Validation failure
    final invalid = await core.createReminder(
      CreateReminderInput(title: '   ', date: LocalDate(2026, 1, 31)),
    );
    expect(invalid.failureOrNull?.code, CoreErrorCode.emptyTitle);

    // Create monthly day-31 all-day reminder
    final createdRes = await core.createReminder(
      CreateReminderInput(
        title: '  Fechar fatura  ',
        notes: '  Cartao principal  ',
        date: LocalDate(2026, 1, 31),
        recurrence: RecurrenceRule.monthly,
        color: ReminderColorToken.coral,
      ),
    );
    expect(createdRes.isOk, isTrue);
    final created = createdRes.valueOrNull!;
    expect(created.title, 'Fechar fatura');
    expect(created.notes, 'Cartao principal');

    // Month stream reflects Feb 28 clamped occurrence + Carnaval optional points
    final febSummary = await core.watchMonth(2026, 2).first;
    expect(febSummary.days[LocalDate(2026, 2, 28)]?.reminderCount, 1);
    expect(febSummary.days[LocalDate(2026, 2, 17)]?.hasOptionalPoint, isTrue);

    // Toggle recurring occurrence completion on Feb 28 leaves Mar 31 open
    final toggleRes = await core.toggleOccurrenceCompletion(
      reminderId: created.id,
      occurrenceDate: LocalDate(2026, 2, 28),
    );
    expect(toggleRes.isOk, isTrue);

    final feb28 = await core.watchDayOccurrences(LocalDate(2026, 2, 28)).first;
    final mar31 = await core.watchDayOccurrences(LocalDate(2026, 3, 31)).first;
    expect(feb28.single.isCompleted, isTrue);
    expect(mar31.single.isCompleted, isFalse);

    // Update reminder
    final updatedRes = await core.updateReminder(
      UpdateReminderInput(
        id: created.id,
        title: 'Pagar fatura',
        date: created.date,
        time: LocalTime(14, 30),
        notes: null,
        recurrence: RecurrenceRule.monthly,
        color: ReminderColorToken.amber,
        notificationsEnabled: true,
      ),
    );
    expect(updatedRes.isOk, isTrue);
    expect(updatedRes.valueOrNull?.title, 'Pagar fatura');
    expect(updatedRes.valueOrNull?.time, LocalTime(14, 30));

    // Delete & verify NotFoundFailure
    final delRes = await core.deleteReminder(created.id);
    expect(delRes.isOk, isTrue);
    final missingRes = await core.getReminderById(created.id);
    expect(missingRes.failureOrNull?.code, CoreErrorCode.reminderNotFound);
  });

  test('changing defaultAllDayNotifyTime reschedules all-day notifications',
      () async {
    await core.createReminder(
      CreateReminderInput(
        title: 'Lembrete dia inteiro',
        date: LocalDate(2026, 1, 20),
      ),
    );
    expect(notifGateway.scheduled.first.scheduledAt.hour, 9);
    expect(notifGateway.scheduled.first.scheduledAt.minute, 0);

    final settingsRes = await core.updateSettings(
      AppSettings(defaultAllDayNotifyTime: LocalTime(7, 45)),
    );
    expect(settingsRes.isOk, isTrue);
    expect(notifGateway.scheduled.first.scheduledAt.hour, 7);
    expect(notifGateway.scheduled.first.scheduledAt.minute, 45);
  });

  test('onAppResumed reschedules when timezone changes', () async {
    await core.createReminder(
      CreateReminderInput(
        title: 'Reuniao',
        date: LocalDate(2026, 1, 20),
        time: LocalTime(10, 0),
      ),
    );
    final callsBefore = notifGateway.cancelAllCalls;

    tzProvider.timezoneName = 'America/Manaus';
    await core.onAppResumed();

    expect(notifGateway.cancelAllCalls, greaterThan(callsBefore));
    expect(
      notifGateway.scheduled.first.scheduledAt.location.name,
      'America/Manaus',
    );
  });

  test('exportBackupJson and importBackupJson support merge and replace',
      () async {
    final r1 = (await core.createReminder(
      CreateReminderInput(title: 'Item A', date: LocalDate(2026, 2, 1)),
    ))
        .valueOrNull!;
    final exported = (await core.exportBackupJson()).valueOrNull!;

    // Add a second item after export
    await core.createReminder(
      CreateReminderInput(title: 'Item B', date: LocalDate(2026, 2, 2)),
    );

    // Merge skips existing Item A and keeps Item B
    final mergeReport = (await core.importBackupJson(exported)).valueOrNull!;
    expect(mergeReport.importedCount, 0);
    expect(mergeReport.skippedCount, 1);
    expect(mergeReport.replacedExisting, isFalse);

    // Replace wipes Item B and restores only Item A
    final replaceReport =
        (await core.importBackupJson(exported, replaceExisting: true))
            .valueOrNull!;
    expect(replaceReport.importedCount, 1);
    expect(replaceReport.replacedExisting, isTrue);

    final restored = await core.getReminderById(r1.id);
    expect(restored.isOk, isTrue);
  });

  test('skipReleaseTag persists in SQLite and suppresses update prompt',
      () async {
    final beforeSkip = await core.checkForUpdate();
    expect(beforeSkip.valueOrNull?.tagName, 'v0.2.0');

    final skipRes = await core.skipReleaseTag('v0.2.0');
    expect(skipRes.isOk, isTrue);

    final afterSkip = await core.checkForUpdate();
    expect(afterSkip.isOk, isTrue);
    expect(afterSkip.valueOrNull, isNull);
  });

  test('themeMode persists in SQLite settings and emits reactively', () async {
    final initial = await core.watchSettings().first;
    expect(initial.themeMode, AppThemeMode.system);

    final saveRes = await core.updateSettings(
      initial.copyWith(themeMode: AppThemeMode.dark),
    );
    expect(saveRes.isOk, isTrue);

    final updated = await core.watchSettings().first;
    expect(updated.themeMode, AppThemeMode.dark);
  });
}
