import 'domain/failures.dart';
import 'domain/local_date.dart';
import 'domain/models.dart';
import 'domain/result.dart';

export 'domain/enums.dart';
export 'domain/failures.dart';
export 'domain/local_date.dart';
export 'domain/local_time.dart';
export 'domain/models.dart';
export 'domain/result.dart';

abstract interface class CalendariumCore {
  // Ciclo de vida
  Future<Result<void, CoreFailure>> initialize();
  Future<void> onAppResumed();
  Future<Result<void, CoreFailure>> rescheduleAllNotifications();
  Future<void> dispose();

  // Leituras reativas (Streams)
  Stream<CalendarMonthData> watchMonth(int year, int month);
  Stream<List<TimelineOccurrence>> watchDayOccurrences(LocalDate date);
  Stream<List<TimelineOccurrence>> watchTimeline(TimelineFilter filter);
  Stream<AppSettings> watchSettings();
  Stream<UpdateProgress> watchUpdateProgress();

  // Consultas pontuais
  Future<Result<Reminder, CoreFailure>> getReminderById(String id);
  List<AutoBrazilDate> getBrazilDatesForYear(int year);

  // Comandos de lembretes
  Future<Result<Reminder, CoreFailure>> createReminder(
    CreateReminderInput input,
  );
  Future<Result<Reminder, CoreFailure>> updateReminder(
    UpdateReminderInput input,
  );
  Future<Result<void, CoreFailure>> deleteReminder(String id);
  Future<Result<Reminder, CoreFailure>> toggleOccurrenceCompletion({
    required String reminderId,
    required LocalDate occurrenceDate,
  });

  // Configuracoes e permissoes
  Future<Result<AppSettings, CoreFailure>> updateSettings(AppSettings settings);
  Future<Result<bool, CoreFailure>> requestNotificationPermission();

  // Backup local JSON
  Future<Result<String, CoreFailure>> exportBackupJson();
  Future<Result<ImportBackupReport, CoreFailure>> importBackupJson(
    String jsonPayload, {
    bool replaceExisting = false,
  });

  // Atualizacao via GitHub Releases
  Future<Result<ReleaseInfo?, CoreFailure>> checkForUpdate({
    bool ignoreSkippedTag = false,
  });
  Future<Result<void, CoreFailure>> startAndroidUpdate(ReleaseInfo release);
  Future<Result<void, CoreFailure>> openIosSideStoreUpdate(ReleaseInfo release);
  Future<Result<void, CoreFailure>> skipReleaseTag(String tagName);
}
