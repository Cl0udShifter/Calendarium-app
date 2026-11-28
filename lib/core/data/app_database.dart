import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('ReminderRow')
@TableIndex(name: 'idx_reminders_date_iso', columns: <Symbol>{#dateIso})
@TableIndex(name: 'idx_reminders_recurrence', columns: <Symbol>{#recurrence})
class RemindersTable extends Table {
  @override
  String get tableName => 'reminders';

  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get dateIso => text().named('date_iso')();
  TextColumn get timeIso => text().named('time_iso').nullable()();
  TextColumn get recurrence => text()();
  TextColumn get colorToken => text().named('color_token')();
  BoolColumn get notificationsEnabled => boolean()
      .named('notifications_enabled')
      .withDefault(const Constant<bool>(true))();
  BoolColumn get isCompleted => boolean()
      .named('is_completed')
      .withDefault(const Constant<bool>(false))();
  TextColumn get lastCompletedDateIso =>
      text().named('last_completed_date_iso').nullable()();
  IntColumn get createdAtUtc => integer().named('created_at_utc')();
  IntColumn get updatedAtUtc => integer().named('updated_at_utc')();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('AppSettingsRow')
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  IntColumn get id => integer()();
  TextColumn get defaultAllDayTimeIso => text()
      .named('default_all_day_time_iso')
      .withDefault(const Constant<String>('09:00'))();
  BoolColumn get weekStartsOnMonday => boolean()
      .named('week_starts_on_monday')
      .withDefault(const Constant<bool>(false))();
  BoolColumn get showNationalHolidays => boolean()
      .named('show_national_holidays')
      .withDefault(const Constant<bool>(true))();
  BoolColumn get showOptionalPoints => boolean()
      .named('show_optional_points')
      .withDefault(const Constant<bool>(true))();
  BoolColumn get showCommemorativeDates => boolean()
      .named('show_commemorative_dates')
      .withDefault(const Constant<bool>(true))();
  BoolColumn get notifyOnBrazilHolidays => boolean()
      .named('notify_on_brazil_holidays')
      .withDefault(const Constant<bool>(false))();
  BoolColumn get autoCheckUpdatesOnLaunch => boolean()
      .named('auto_check_updates_on_launch')
      .withDefault(const Constant<bool>(true))();
  TextColumn get skippedReleaseTag =>
      text().named('skipped_release_tag').nullable()();
  TextColumn get themeMode => text()
      .named('theme_mode')
      .withDefault(const Constant<String>('system'))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<String> get customConstraints => const <String>['CHECK (id = 1)'];
}

@DriftDatabase(tables: <Type>[RemindersTable, AppSettingsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'calendarium_db'));

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _ensureDefaultSettingsRow();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(appSettingsTable, appSettingsTable.themeMode);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await _ensureDefaultSettingsRow();
        },
      );

  Future<void> _ensureDefaultSettingsRow() async {
    await into(appSettingsTable).insert(
      const AppSettingsTableCompanion(id: Value<int>(1)),
      mode: InsertMode.insertOrIgnore,
    );
  }
}
