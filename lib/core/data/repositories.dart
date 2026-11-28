import '../domain/models.dart';

abstract interface class ReminderRepository {
  Stream<List<Reminder>> watchAll();
  Future<List<Reminder>> getAll();
  Future<Reminder?> getById(String id);
  Future<void> insert(Reminder reminder);
  Future<void> update(Reminder reminder);
  Future<bool> deleteById(String id);
  Future<ImportBackupReport> importReminders(
    List<Reminder> reminders, {
    required bool replaceExisting,
  });
}

abstract interface class SettingsRepository {
  Stream<AppSettings> watch();
  Future<AppSettings> get();
  Future<void> save(AppSettings settings);
}
