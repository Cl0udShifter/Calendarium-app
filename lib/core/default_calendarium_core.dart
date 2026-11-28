import 'dart:async';

import 'package:uuid/uuid.dart';

import 'calendarium_core.dart';
import 'data/app_database.dart';
import 'data/backup_codec.dart';
import 'data/drift_repositories.dart';
import 'data/repositories.dart';
import 'domain/brazil_dates_engine.dart';
import 'domain/recurrence_engine.dart';
import 'domain/reminder_validator.dart';
import 'services/github_updater.dart';
import 'services/notification_scheduler.dart';

final class DefaultCalendariumCore implements CalendariumCore {
  DefaultCalendariumCore({
    required ReminderRepository reminderRepository,
    required SettingsRepository settingsRepository,
    required NotificationScheduler notificationScheduler,
    required GitHubUpdater updater,
    BrazilDatesEngine? brazilDatesEngine,
    AppVersionProvider? versionProvider,
    DateTime Function()? clock,
    String Function()? idGenerator,
    Future<void> Function()? onDispose,
  })  : _reminderRepo = reminderRepository,
        _settingsRepo = settingsRepository,
        _scheduler = notificationScheduler,
        _updater = updater,
        _brazilDates = brazilDatesEngine ?? BrazilDatesEngine(),
        _versionProvider = versionProvider ?? PackageInfoVersionProvider(),
        _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator ?? const Uuid().v4,
        _onDispose = onDispose;

  factory DefaultCalendariumCore.create() {
    final db = AppDatabase();
    final brazilDates = BrazilDatesEngine();
    final versionProvider = PackageInfoVersionProvider();
    return DefaultCalendariumCore(
      reminderRepository: DriftReminderRepository(db),
      settingsRepository: DriftSettingsRepository(db),
      notificationScheduler: NotificationScheduler(
        gateway: FlutterLocalNotificationGateway(),
        brazilDatesEngine: brazilDates,
      ),
      updater: GitHubUpdater(versionProvider: versionProvider),
      brazilDatesEngine: brazilDates,
      versionProvider: versionProvider,
      onDispose: db.close,
    );
  }

  final ReminderRepository _reminderRepo;
  final SettingsRepository _settingsRepo;
  final NotificationScheduler _scheduler;
  final GitHubUpdater _updater;
  final BrazilDatesEngine _brazilDates;
  final AppVersionProvider _versionProvider;
  final DateTime Function() _clock;
  final String Function() _idGenerator;
  final Future<void> Function()? _onDispose;

  LocalDate? _lastActiveDate;

  @override
  Future<Result<void, CoreFailure>> initialize() async {
    try {
      await _settingsRepo.get();
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbOpenFailed,
          message: 'Falha ao abrir banco de dados local.',
          cause: e,
        ),
      );
    }

    await _scheduler.initialize();
    _lastActiveDate = LocalDate.fromDateTime(_clock());
    await rescheduleAllNotifications();
    return const Ok(null);
  }

  @override
  Future<void> onAppResumed() async {
    final today = LocalDate.fromDateTime(_clock());
    final tzChanged = await _scheduler.hasTimezoneChanged();
    if (tzChanged || _lastActiveDate != today) {
      _lastActiveDate = today;
      await rescheduleAllNotifications();
    }
  }

  @override
  Future<Result<void, CoreFailure>> rescheduleAllNotifications() async {
    final List<Reminder> reminders;
    final AppSettings settings;
    try {
      reminders = await _reminderRepo.getAll();
      settings = await _settingsRepo.get();
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbReadFailed,
          message: 'Falha ao carregar dados para agendar notificacoes.',
          cause: e,
        ),
      );
    }

    final result = await _scheduler.rescheduleAll(
      reminders: reminders,
      settings: settings,
    );
    return result.fold(
      onOk: (_) => const Ok(null),
      onErr: Err<void, CoreFailure>.new,
    );
  }

  @override
  Future<void> dispose() async {
    await _updater.dispose();
    await _onDispose?.call();
  }

  @override
  Stream<CalendarMonthData> watchMonth(int year, int month) {
    final firstDay = LocalDate(year, month, 1);
    final lastDay = LocalDate(year, month, LocalDate.daysInMonth(year, month));
    return _combineLatest2<List<Reminder>, AppSettings, CalendarMonthData>(
      _reminderRepo.watchAll(),
      _settingsRepo.watch(),
      (reminders, settings) {
        final autoDates = _brazilDates.getDatesInRange(
          firstDay,
          lastDay,
          settings: settings,
        );
        return RecurrenceEngine.buildMonthSummary(
          year: year,
          month: month,
          reminders: reminders,
          autoDates: autoDates,
        );
      },
    );
  }

  @override
  Stream<List<TimelineOccurrence>> watchDayOccurrences(LocalDate date) {
    return watchTimeline(
      TimelineFilter(fromDate: date, toDate: date),
    );
  }

  @override
  Stream<List<TimelineOccurrence>> watchTimeline(TimelineFilter filter) {
    return _combineLatest2<List<Reminder>, AppSettings,
        List<TimelineOccurrence>>(
      _reminderRepo.watchAll(),
      _settingsRepo.watch(),
      (reminders, settings) {
        final autoDates = filter.includeAutoBrazilDates
            ? _brazilDates.getDatesInRange(
                filter.fromDate,
                filter.toDate,
                settings: settings,
              )
            : const <AutoBrazilDate>[];
        return RecurrenceEngine.buildTimeline(
          reminders: reminders,
          autoDates: autoDates,
          filter: filter,
        );
      },
    );
  }

  @override
  Stream<AppSettings> watchSettings() => _settingsRepo.watch();

  @override
  Stream<UpdateProgress> watchUpdateProgress() => _updater.watchProgress();

  @override
  Future<Result<Reminder, CoreFailure>> getReminderById(String id) async {
    try {
      final reminder = await _reminderRepo.getById(id);
      if (reminder == null) {
        return Err(
          NotFoundFailure(
            entity: 'Reminder',
            id: id,
            code: CoreErrorCode.reminderNotFound,
            message: 'Lembrete nao encontrado.',
          ),
        );
      }
      return Ok(reminder);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbReadFailed,
          message: 'Falha ao ler lembrete do banco de dados.',
          cause: e,
        ),
      );
    }
  }

  @override
  List<AutoBrazilDate> getBrazilDatesForYear(int year) {
    return _brazilDates.getDatesForYear(year);
  }

  @override
  Future<Result<Reminder, CoreFailure>> createReminder(
    CreateReminderInput input,
  ) async {
    final textResult = ReminderValidator.validateText(
      title: input.title,
      notes: input.notes,
    );
    if (textResult
        case Err<SanitizedReminderText, CoreFailure>(
          failure: final f,
        )) {
      return Err(f);
    }
    final sanitized =
        (textResult as Ok<SanitizedReminderText, CoreFailure>).value;

    final nowUtc = _clock().toUtc();
    final reminder = Reminder(
      id: _idGenerator(),
      title: sanitized.title,
      notes: sanitized.notes,
      date: input.date,
      time: input.time,
      recurrence: input.recurrence,
      color: input.color,
      notificationsEnabled: input.notificationsEnabled,
      isCompleted: false,
      createdAtUtc: nowUtc,
      updatedAtUtc: nowUtc,
    );

    try {
      await _reminderRepo.insert(reminder);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao salvar novo lembrete.',
          cause: e,
        ),
      );
    }

    await rescheduleAllNotifications();
    return Ok(reminder);
  }

  @override
  Future<Result<Reminder, CoreFailure>> updateReminder(
    UpdateReminderInput input,
  ) async {
    final textResult = ReminderValidator.validateText(
      title: input.title,
      notes: input.notes,
    );
    if (textResult
        case Err<SanitizedReminderText, CoreFailure>(
          failure: final f,
        )) {
      return Err(f);
    }
    final sanitized =
        (textResult as Ok<SanitizedReminderText, CoreFailure>).value;

    final Reminder? existing;
    try {
      existing = await _reminderRepo.getById(input.id);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbReadFailed,
          message: 'Falha ao consultar lembrete existente.',
          cause: e,
        ),
      );
    }

    if (existing == null) {
      return Err(
        NotFoundFailure(
          entity: 'Reminder',
          id: input.id,
          code: CoreErrorCode.reminderNotFound,
          message: 'Lembrete nao encontrado para edicao.',
        ),
      );
    }

    final switchedRecurrenceKind =
        existing.isRecurring != (input.recurrence != RecurrenceRule.none);
    final updated = existing.copyWith(
      title: sanitized.title,
      notes: sanitized.notes,
      date: input.date,
      time: input.time,
      recurrence: input.recurrence,
      color: input.color,
      notificationsEnabled: input.notificationsEnabled,
      isCompleted: switchedRecurrenceKind ? false : existing.isCompleted,
      lastCompletedOccurrenceDate:
          switchedRecurrenceKind ? null : existing.lastCompletedOccurrenceDate,
      updatedAtUtc: _clock().toUtc(),
    );

    try {
      await _reminderRepo.update(updated);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao atualizar lembrete.',
          cause: e,
        ),
      );
    }

    await rescheduleAllNotifications();
    return Ok(updated);
  }

  @override
  Future<Result<void, CoreFailure>> deleteReminder(String id) async {
    final bool deleted;
    try {
      deleted = await _reminderRepo.deleteById(id);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao remover lembrete.',
          cause: e,
        ),
      );
    }

    if (!deleted) {
      return Err(
        NotFoundFailure(
          entity: 'Reminder',
          id: id,
          code: CoreErrorCode.reminderNotFound,
          message: 'Lembrete nao encontrado para remocao.',
        ),
      );
    }

    await rescheduleAllNotifications();
    return const Ok(null);
  }

  @override
  Future<Result<Reminder, CoreFailure>> toggleOccurrenceCompletion({
    required String reminderId,
    required LocalDate occurrenceDate,
  }) async {
    final Reminder? existing;
    try {
      existing = await _reminderRepo.getById(reminderId);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbReadFailed,
          message: 'Falha ao carregar lembrete.',
          cause: e,
        ),
      );
    }

    if (existing == null) {
      return Err(
        NotFoundFailure(
          entity: 'Reminder',
          id: reminderId,
          code: CoreErrorCode.reminderNotFound,
          message: 'Lembrete nao encontrado.',
        ),
      );
    }

    final Reminder updated;
    if (!existing.isRecurring) {
      updated = existing.copyWith(
        isCompleted: !existing.isCompleted,
        updatedAtUtc: _clock().toUtc(),
      );
    } else {
      final currentlyCompleted = RecurrenceEngine.isOccurrenceCompleted(
        existing,
        occurrenceDate,
      );
      final LocalDate? nextLastCompleted;
      if (currentlyCompleted) {
        final previousDay = occurrenceDate.addDays(-1);
        nextLastCompleted = previousDay < existing.date ? null : previousDay;
      } else {
        nextLastCompleted = occurrenceDate;
      }
      updated = existing.copyWith(
        lastCompletedOccurrenceDate: nextLastCompleted,
        updatedAtUtc: _clock().toUtc(),
      );
    }

    try {
      await _reminderRepo.update(updated);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao atualizar status de conclusao.',
          cause: e,
        ),
      );
    }

    await rescheduleAllNotifications();
    return Ok(updated);
  }

  @override
  Future<Result<AppSettings, CoreFailure>> updateSettings(
    AppSettings settings,
  ) async {
    final AppSettings previous;
    try {
      previous = await _settingsRepo.get();
      await _settingsRepo.save(settings);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao salvar configuracoes.',
          cause: e,
        ),
      );
    }

    final affectsNotifications = previous.defaultAllDayNotifyTime !=
            settings.defaultAllDayNotifyTime ||
        previous.notifyOnBrazilHolidays != settings.notifyOnBrazilHolidays ||
        previous.showNationalHolidays != settings.showNationalHolidays;
    if (affectsNotifications) {
      await rescheduleAllNotifications();
    }

    return Ok(settings);
  }

  @override
  Future<Result<bool, CoreFailure>> requestNotificationPermission() {
    return _scheduler.requestPermission();
  }

  @override
  Future<Result<String, CoreFailure>> exportBackupJson() async {
    try {
      final settings = await _settingsRepo.get();
      final reminders = await _reminderRepo.getAll();
      final appVersion = await _versionProvider.getCurrentVersion();
      final bundle = BackupBundle(
        schemaVersion: BackupBundle.currentSchemaVersion,
        exportedAtUtc: _clock().toUtc(),
        appVersion: appVersion,
        settings: settings,
        reminders: reminders,
      );
      return Ok(BackupCodec.encode(bundle));
    } on Exception catch (e) {
      return Err(
        BackupFailure(
          code: CoreErrorCode.backupIoError,
          message: 'Falha ao exportar backup JSON: $e',
        ),
      );
    }
  }

  @override
  Future<Result<ImportBackupReport, CoreFailure>> importBackupJson(
    String jsonPayload, {
    bool replaceExisting = false,
  }) async {
    final decoded = BackupCodec.decode(jsonPayload);
    if (decoded case Err<BackupBundle, CoreFailure>(failure: final f)) {
      return Err(f);
    }
    final bundle = (decoded as Ok<BackupBundle, CoreFailure>).value;

    final ImportBackupReport report;
    try {
      report = await _reminderRepo.importReminders(
        bundle.reminders,
        replaceExisting: replaceExisting,
      );
      await _settingsRepo.save(bundle.settings);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao importar backup no banco de dados.',
          cause: e,
        ),
      );
    }

    await rescheduleAllNotifications();
    return Ok(report);
  }

  @override
  Future<Result<ReleaseInfo?, CoreFailure>> checkForUpdate({
    bool ignoreSkippedTag = false,
  }) async {
    final AppSettings settings;
    try {
      settings = await _settingsRepo.get();
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbReadFailed,
          message: 'Falha ao ler configuracoes de atualizacao.',
          cause: e,
        ),
      );
    }

    return _updater.checkForUpdate(
      skippedReleaseTag: settings.skippedReleaseTag,
      ignoreSkippedTag: ignoreSkippedTag,
    );
  }

  @override
  Future<Result<void, CoreFailure>> startAndroidUpdate(ReleaseInfo release) {
    return _updater.startAndroidUpdate(release);
  }

  @override
  Future<Result<void, CoreFailure>> openIosSideStoreUpdate(
    ReleaseInfo release,
  ) {
    return _updater.openIosSideStoreUpdate(release);
  }

  @override
  Future<Result<void, CoreFailure>> skipReleaseTag(String tagName) async {
    try {
      final current = await _settingsRepo.get();
      await _settingsRepo.save(current.copyWith(skippedReleaseTag: tagName));
      return const Ok(null);
    } on Exception catch (e) {
      return Err(
        StorageFailure(
          code: CoreErrorCode.dbWriteFailed,
          message: 'Falha ao salvar versao ignorada.',
          cause: e,
        ),
      );
    }
  }
}

Stream<R> _combineLatest2<A, B, R>(
  Stream<A> streamA,
  Stream<B> streamB,
  R Function(A a, B b) combiner,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  A? latestA;
  B? latestB;
  var hasA = false;
  var hasB = false;
  var doneA = false;
  var doneB = false;

  void emitIfReady() {
    if (hasA && hasB && !controller.isClosed) {
      controller.add(combiner(latestA as A, latestB as B));
    }
  }

  void closeIfBothDone() {
    if (doneA && doneB && !controller.isClosed) {
      unawaited(controller.close());
    }
  }

  controller = StreamController<R>(
    onListen: () {
      subA = streamA.listen(
        (a) {
          latestA = a;
          hasA = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: () {
          doneA = true;
          closeIfBothDone();
        },
      );
      subB = streamB.listen(
        (b) {
          latestB = b;
          hasB = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: () {
          doneB = true;
          closeIfBothDone();
        },
      );
    },
    onCancel: () async {
      await subA?.cancel();
      await subB?.cancel();
      if (!controller.isClosed) {
        await controller.close();
      }
    },
  );

  return controller.stream;
}
