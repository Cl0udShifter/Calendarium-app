import 'package:drift/drift.dart';

import '../domain/enums.dart';
import '../domain/local_date.dart';
import '../domain/local_time.dart';
import '../domain/models.dart';
import 'app_database.dart';
import 'repositories.dart';

final class DriftReminderRepository implements ReminderRepository {
  DriftReminderRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Reminder>> watchAll() {
    final query = _db.select(_db.remindersTable)
      ..orderBy(<OrderingTerm Function(RemindersTable)>[
        (RemindersTable t) => OrderingTerm.asc(t.dateIso),
        (RemindersTable t) => OrderingTerm.asc(t.createdAtUtc),
      ]);
    return query.watch().map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Future<List<Reminder>> getAll() async {
    final query = _db.select(_db.remindersTable)
      ..orderBy(<OrderingTerm Function(RemindersTable)>[
        (RemindersTable t) => OrderingTerm.asc(t.dateIso),
        (RemindersTable t) => OrderingTerm.asc(t.createdAtUtc),
      ]);
    final rows = await query.get();
    return rows.map(_mapRow).toList();
  }

  @override
  Future<Reminder?> getById(String id) async {
    final query = _db.select(_db.remindersTable)
      ..where((RemindersTable t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<void> insert(Reminder reminder) async {
    await _db.into(_db.remindersTable).insert(_toCompanion(reminder));
  }

  @override
  Future<void> update(Reminder reminder) async {
    await (_db.update(_db.remindersTable)
          ..where((RemindersTable t) => t.id.equals(reminder.id)))
        .write(_toCompanion(reminder));
  }

  @override
  Future<bool> deleteById(String id) async {
    final deleted = await (_db.delete(_db.remindersTable)
          ..where((RemindersTable t) => t.id.equals(id)))
        .go();
    return deleted > 0;
  }

  @override
  Future<ImportBackupReport> importReminders(
    List<Reminder> reminders, {
    required bool replaceExisting,
  }) async {
    return _db.transaction(() async {
      var importedCount = 0;
      var skippedCount = 0;

      if (replaceExisting) {
        await _db.delete(_db.remindersTable).go();
        for (final reminder in reminders) {
          await _db.into(_db.remindersTable).insert(
                _toCompanion(reminder),
                mode: InsertMode.insertOrReplace,
              );
          importedCount++;
        }
      } else {
        final existingRows = await _db.select(_db.remindersTable).get();
        final existingIds = existingRows.map((row) => row.id).toSet();
        for (final reminder in reminders) {
          if (existingIds.contains(reminder.id)) {
            skippedCount++;
            continue;
          }
          await _db.into(_db.remindersTable).insert(_toCompanion(reminder));
          existingIds.add(reminder.id);
          importedCount++;
        }
      }

      return ImportBackupReport(
        importedCount: importedCount,
        skippedCount: skippedCount,
        replacedExisting: replaceExisting,
      );
    });
  }

  Reminder _mapRow(ReminderRow row) {
    return Reminder(
      id: row.id,
      title: row.title,
      notes: row.notes,
      date: LocalDate.parse(row.dateIso),
      time: row.timeIso == null ? null : LocalTime.parse(row.timeIso!),
      recurrence: RecurrenceRule.fromWireValue(row.recurrence),
      color: ReminderColorToken.fromWireValue(row.colorToken),
      notificationsEnabled: row.notificationsEnabled,
      isCompleted: row.isCompleted,
      lastCompletedOccurrenceDate: row.lastCompletedDateIso == null
          ? null
          : LocalDate.parse(row.lastCompletedDateIso!),
      createdAtUtc: DateTime.fromMillisecondsSinceEpoch(
        row.createdAtUtc,
        isUtc: true,
      ),
      updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
        row.updatedAtUtc,
        isUtc: true,
      ),
    );
  }

  RemindersTableCompanion _toCompanion(Reminder reminder) {
    return RemindersTableCompanion(
      id: Value<String>(reminder.id),
      title: Value<String>(reminder.title),
      notes: Value<String?>(reminder.notes),
      dateIso: Value<String>(reminder.date.toIsoString()),
      timeIso: Value<String?>(reminder.time?.toIsoString()),
      recurrence: Value<String>(reminder.recurrence.wireValue),
      colorToken: Value<String>(reminder.color.wireValue),
      notificationsEnabled: Value<bool>(reminder.notificationsEnabled),
      isCompleted: Value<bool>(reminder.isCompleted),
      lastCompletedDateIso: Value<String?>(
        reminder.lastCompletedOccurrenceDate?.toIsoString(),
      ),
      createdAtUtc: Value<int>(
        reminder.createdAtUtc.toUtc().millisecondsSinceEpoch,
      ),
      updatedAtUtc: Value<int>(
        reminder.updatedAtUtc.toUtc().millisecondsSinceEpoch,
      ),
    );
  }
}

final class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<AppSettings> watch() {
    final query = _db.select(_db.appSettingsTable)
      ..where((AppSettingsTable t) => t.id.equals(1));
    return query.watchSingleOrNull().map(
          (row) => row == null ? const AppSettings() : _mapRow(row),
        );
  }

  @override
  Future<AppSettings> get() async {
    final query = _db.select(_db.appSettingsTable)
      ..where((AppSettingsTable t) => t.id.equals(1));
    final row = await query.getSingleOrNull();
    return row == null ? const AppSettings() : _mapRow(row);
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
          AppSettingsTableCompanion(
            id: const Value<int>(1),
            defaultAllDayTimeIso: Value<String>(
              settings.defaultAllDayNotifyTime.toIsoString(),
            ),
            weekStartsOnMonday: Value<bool>(settings.weekStartsOnMonday),
            showNationalHolidays: Value<bool>(settings.showNationalHolidays),
            showOptionalPoints: Value<bool>(settings.showOptionalPoints),
            showCommemorativeDates: Value<bool>(
              settings.showCommemorativeDates,
            ),
            notifyOnBrazilHolidays: Value<bool>(
              settings.notifyOnBrazilHolidays,
            ),
            autoCheckUpdatesOnLaunch: Value<bool>(
              settings.autoCheckUpdatesOnLaunch,
            ),
            skippedReleaseTag: Value<String?>(settings.skippedReleaseTag),
            themeMode: Value<String>(settings.themeMode.wireValue),
          ),
        );
  }

  AppSettings _mapRow(AppSettingsRow row) {
    return AppSettings(
      defaultAllDayNotifyTime: LocalTime.parse(row.defaultAllDayTimeIso),
      weekStartsOnMonday: row.weekStartsOnMonday,
      showNationalHolidays: row.showNationalHolidays,
      showOptionalPoints: row.showOptionalPoints,
      showCommemorativeDates: row.showCommemorativeDates,
      notifyOnBrazilHolidays: row.notifyOnBrazilHolidays,
      autoCheckUpdatesOnLaunch: row.autoCheckUpdatesOnLaunch,
      skippedReleaseTag: row.skippedReleaseTag,
      themeMode:
          AppThemeMode.tryFromWireValue(row.themeMode) ?? AppThemeMode.system,
    );
  }
}
