import 'dart:async';

import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/domain/brazil_dates_engine.dart';
import 'package:calendarium_app/core/domain/recurrence_engine.dart';
import 'package:calendarium_app/core/domain/reminder_validator.dart';
import 'package:calendarium_app/ui/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCalendariumCore implements CalendariumCore {
  FakeCalendariumCore({
    List<Reminder>? initialReminders,
    AppSettings initialSettings = const AppSettings(),
    UpdateProgress initialUpdateProgress = UpdateProgress.idle,
    this.initResult = const Ok<void, CoreFailure>(null),
    this.checkUpdateResult = const Ok<ReleaseInfo?, CoreFailure>(null),
    this.importFailure,
  })  : _reminders = List<Reminder>.of(initialReminders ?? const <Reminder>[]),
        _settings = initialSettings,
        _updateProgress = initialUpdateProgress {
    _settingsController.add(_settings);
    _remindersController.add(List<Reminder>.unmodifiable(_reminders));
    _updateController.add(_updateProgress);
  }

  final BrazilDatesEngine _brazilDates = BrazilDatesEngine();
  final List<Reminder> _reminders;
  AppSettings _settings;
  UpdateProgress _updateProgress;
  final Result<void, CoreFailure> initResult;
  final Result<ReleaseInfo?, CoreFailure> checkUpdateResult;
  final CoreFailure? importFailure;

  int initCalls = 0;
  int nextId = 1;
  bool androidUpdateStarted = false;
  bool iosUpdateOpened = false;
  String? skippedTag;

  final StreamController<List<Reminder>> _remindersController =
      StreamController<List<Reminder>>.broadcast();
  final StreamController<AppSettings> _settingsController =
      StreamController<AppSettings>.broadcast();
  final StreamController<UpdateProgress> _updateController =
      StreamController<UpdateProgress>.broadcast();

  void emitUpdateProgress(UpdateProgress progress) {
    _updateProgress = progress;
    _updateController.add(progress);
  }

  void _emitState() {
    _remindersController.add(List<Reminder>.unmodifiable(_reminders));
    _settingsController.add(_settings);
  }

  @override
  Future<Result<void, CoreFailure>> initialize() async {
    initCalls++;
    return initResult;
  }

  @override
  Future<void> onAppResumed() async {}

  @override
  Future<Result<void, CoreFailure>> rescheduleAllNotifications() async =>
      const Ok<void, CoreFailure>(null);

  @override
  Future<void> dispose() async {
    await _remindersController.close();
    await _settingsController.close();
    await _updateController.close();
  }

  @override
  Stream<CalendarMonthData> watchMonth(int year, int month) async* {
    CalendarMonthData build() {
      final first = LocalDate(year, month, 1);
      final last = LocalDate(year, month, LocalDate.daysInMonth(year, month));
      final autoDates = _brazilDates.getDatesInRange(
        first,
        last,
        settings: _settings,
      );
      return RecurrenceEngine.buildMonthSummary(
        year: year,
        month: month,
        reminders: _reminders,
        autoDates: autoDates,
      );
    }

    yield build();
    await for (final _ in _mergeSignals()) {
      yield build();
    }
  }

  @override
  Stream<List<TimelineOccurrence>> watchDayOccurrences(LocalDate date) {
    return watchTimeline(TimelineFilter(fromDate: date, toDate: date));
  }

  @override
  Stream<List<TimelineOccurrence>> watchTimeline(TimelineFilter filter) async* {
    List<TimelineOccurrence> build() {
      final autoDates = filter.includeAutoBrazilDates
          ? _brazilDates.getDatesInRange(
              filter.fromDate,
              filter.toDate,
              settings: _settings,
            )
          : const <AutoBrazilDate>[];
      return RecurrenceEngine.buildTimeline(
        reminders: _reminders,
        autoDates: autoDates,
        filter: filter,
      );
    }

    yield build();
    await for (final _ in _mergeSignals()) {
      yield build();
    }
  }

  Stream<void> _mergeSignals() {
    late StreamController<void> controller;
    StreamSubscription<List<Reminder>>? subA;
    StreamSubscription<AppSettings>? subB;
    controller = StreamController<void>(
      onListen: () {
        subA = _remindersController.stream.listen((_) {
          if (!controller.isClosed) controller.add(null);
        });
        subB = _settingsController.stream.listen((_) {
          if (!controller.isClosed) controller.add(null);
        });
      },
      onCancel: () async {
        await subA?.cancel();
        await subB?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Stream<AppSettings> watchSettings() async* {
    yield _settings;
    yield* _settingsController.stream;
  }

  @override
  Stream<UpdateProgress> watchUpdateProgress() async* {
    yield _updateProgress;
    yield* _updateController.stream;
  }

  @override
  Future<Result<Reminder, CoreFailure>> getReminderById(String id) async {
    for (final r in _reminders) {
      if (r.id == id) return Ok<Reminder, CoreFailure>(r);
    }
    return Err<Reminder, CoreFailure>(
      NotFoundFailure(
        entity: 'Reminder',
        id: id,
        code: CoreErrorCode.reminderNotFound,
        message: 'Nao encontrado',
      ),
    );
  }

  @override
  List<AutoBrazilDate> getBrazilDatesForYear(int year) =>
      _brazilDates.getDatesForYear(year);

  @override
  Future<Result<Reminder, CoreFailure>> createReminder(
    CreateReminderInput input,
  ) async {
    final check = ReminderValidator.validateText(
      title: input.title,
      notes: input.notes,
    );
    if (check case Err<SanitizedReminderText, CoreFailure>(failure: final f)) {
      return Err<Reminder, CoreFailure>(f);
    }
    final text = (check as Ok<SanitizedReminderText, CoreFailure>).value;
    final now = DateTime.utc(2026, 11, 27, 12);
    final reminder = Reminder(
      id: 'rem-${nextId++}',
      title: text.title,
      notes: text.notes,
      date: input.date,
      time: input.time,
      recurrence: input.recurrence,
      color: input.color,
      notificationsEnabled: input.notificationsEnabled,
      createdAtUtc: now,
      updatedAtUtc: now,
    );
    _reminders.add(reminder);
    _emitState();
    return Ok<Reminder, CoreFailure>(reminder);
  }

  @override
  Future<Result<Reminder, CoreFailure>> updateReminder(
    UpdateReminderInput input,
  ) async {
    final check = ReminderValidator.validateText(
      title: input.title,
      notes: input.notes,
    );
    if (check case Err<SanitizedReminderText, CoreFailure>(failure: final f)) {
      return Err<Reminder, CoreFailure>(f);
    }
    final text = (check as Ok<SanitizedReminderText, CoreFailure>).value;
    final idx = _reminders.indexWhere((r) => r.id == input.id);
    if (idx < 0) {
      return Err<Reminder, CoreFailure>(
        NotFoundFailure(
          entity: 'Reminder',
          id: input.id,
          code: CoreErrorCode.reminderNotFound,
          message: 'Nao encontrado',
        ),
      );
    }
    final updated = _reminders[idx].copyWith(
      title: text.title,
      notes: text.notes,
      date: input.date,
      time: input.time,
      recurrence: input.recurrence,
      color: input.color,
      notificationsEnabled: input.notificationsEnabled,
      updatedAtUtc: DateTime.utc(2026, 11, 27, 13),
    );
    _reminders[idx] = updated;
    _emitState();
    return Ok<Reminder, CoreFailure>(updated);
  }

  @override
  Future<Result<void, CoreFailure>> deleteReminder(String id) async {
    final before = _reminders.length;
    _reminders.removeWhere((r) => r.id == id);
    if (_reminders.length == before) {
      return Err<void, CoreFailure>(
        NotFoundFailure(
          entity: 'Reminder',
          id: id,
          code: CoreErrorCode.reminderNotFound,
          message: 'Nao encontrado',
        ),
      );
    }
    _emitState();
    return const Ok<void, CoreFailure>(null);
  }

  @override
  Future<Result<Reminder, CoreFailure>> toggleOccurrenceCompletion({
    required String reminderId,
    required LocalDate occurrenceDate,
  }) async {
    final idx = _reminders.indexWhere((r) => r.id == reminderId);
    if (idx < 0) {
      return Err<Reminder, CoreFailure>(
        NotFoundFailure(
          entity: 'Reminder',
          id: reminderId,
          code: CoreErrorCode.reminderNotFound,
          message: 'Nao encontrado',
        ),
      );
    }
    final cur = _reminders[idx];
    final next = cur.copyWith(isCompleted: !cur.isCompleted);
    _reminders[idx] = next;
    _emitState();
    return Ok<Reminder, CoreFailure>(next);
  }

  @override
  Future<Result<AppSettings, CoreFailure>> updateSettings(
    AppSettings settings,
  ) async {
    _settings = settings;
    _emitState();
    return Ok<AppSettings, CoreFailure>(settings);
  }

  @override
  Future<Result<bool, CoreFailure>> requestNotificationPermission() async =>
      const Ok<bool, CoreFailure>(true);

  @override
  Future<Result<String, CoreFailure>> exportBackupJson() async =>
      const Ok<String, CoreFailure>('{"schemaVersion":1,"reminders":[]}');

  @override
  Future<Result<ImportBackupReport, CoreFailure>> importBackupJson(
    String jsonPayload, {
    bool replaceExisting = false,
  }) async {
    if (importFailure != null) {
      return Err<ImportBackupReport, CoreFailure>(importFailure!);
    }
    if (!jsonPayload.trim().startsWith('{')) {
      return const Err<ImportBackupReport, CoreFailure>(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'JSON invalido',
        ),
      );
    }
    return Ok<ImportBackupReport, CoreFailure>(
      ImportBackupReport(
        importedCount: 2,
        skippedCount: 0,
        replacedExisting: replaceExisting,
      ),
    );
  }

  @override
  Future<Result<ReleaseInfo?, CoreFailure>> checkForUpdate({
    bool ignoreSkippedTag = false,
  }) async =>
      checkUpdateResult;

  @override
  Future<Result<void, CoreFailure>> startAndroidUpdate(
    ReleaseInfo release,
  ) async {
    androidUpdateStarted = true;
    return const Ok<void, CoreFailure>(null);
  }

  @override
  Future<Result<void, CoreFailure>> openIosSideStoreUpdate(
    ReleaseInfo release,
  ) async {
    iosUpdateOpened = true;
    return const Ok<void, CoreFailure>(null);
  }

  @override
  Future<Result<void, CoreFailure>> skipReleaseTag(String tagName) async {
    skippedTag = tagName;
    emitUpdateProgress(UpdateProgress.idle);
    return const Ok<void, CoreFailure>(null);
  }
}

void main() {
  final today = LocalDate(2026, 11, 27);

  Future<void> pumpApp(
    WidgetTester tester,
    FakeCalendariumCore core, {
    CoreFailure? initialFailure,
    ThemeMode themeMode = ThemeMode.light,
    Size viewport = const Size(390, 844),
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      CalendariumApp(
        core: core,
        initialFailure: initialFailure,
        todayOverride: today,
        themeMode: themeMode,
        autoCheckUpdates: false,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Calendar Mosaico Fixo displays holidays, empty state and Hoje pill',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    expect(find.text('Novembro'), findsOneWidget);
    expect(find.text('Dia livre'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('today_pill_button')), findsNothing);

    // Select Nov 20, 2026 (Consciência Negra - national holiday)
    await tester.tap(find.byKey(const ValueKey<String>('day_cell_2026-11-20')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Consciência Negra'), findsOneWidget);
    expect(find.text('Feriado'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('today_pill_button')),
      findsOneWidget,
    );

    // Tap Hoje pill returns to Nov 27
    await tester.tap(find.byKey(const ValueKey<String>('today_pill_button')));
    await tester.pumpAndSettle();
    expect(find.text('Dia livre'), findsOneWidget);
  });

  testWidgets(
      'Quick-add validates empty title, creates, toggles and edits reminder',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    await tester.tap(find.byKey(const ValueKey<String>('quick_add_fab')));
    await tester.pumpAndSettle();

    // Empty title shows ValidationFailure inline
    await tester
        .tap(find.byKey(const ValueKey<String>('reminder_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Digite um título para o lembrete.'), findsOneWidget);

    // Fill title and save
    await tester.enterText(
      find.byKey(const ValueKey<String>('reminder_title_field')),
      'Fechar fatura do cartao',
    );
    await tester
        .tap(find.byKey(const ValueKey<String>('reminder_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Fechar fatura do cartao'), findsOneWidget);

    // Toggle completion checkbox
    await tester.tap(find.bySemanticsLabel('Concluir Fechar fatura do cartao'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Desmarcar Fechar fatura do cartao'),
      findsOneWidget,
    );

    // Tap card to edit and delete
    await tester.tap(find.text('Fechar fatura do cartao'));
    await tester.pumpAndSettle();
    expect(find.text('Editar lembrete'), findsOneWidget);

    await tester
        .tap(find.byKey(const ValueKey<String>('reminder_delete_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir').last);
    await tester.pumpAndSettle();

    expect(find.text('Fechar fatura do cartao'), findsNothing);
    expect(find.text('Dia livre'), findsOneWidget);
  });

  testWidgets(
      'Reminders tab supports search, filters and empty search recovery',
      (tester) async {
    final now = DateTime.utc(2026, 11, 27, 10);
    final core = FakeCalendariumCore(
      initialReminders: <Reminder>[
        Reminder(
          id: 'r1',
          title: 'Consulta oftalmologista',
          date: today,
          time: LocalTime(14, 30),
          color: ReminderColorToken.sky,
          createdAtUtc: now,
          updatedAtUtc: now,
        ),
      ],
    );
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    await tester.tap(find.byKey(const ValueKey<String>('nav_reminders')));
    await tester.pumpAndSettle();

    expect(find.text('Consulta oftalmologista'), findsOneWidget);

    // Search non-existent query shows empty state with Limpar filtros
    await tester.enterText(
      find.byKey(const ValueKey<String>('timeline_search_field')),
      'inexistente',
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhum resultado encontrado'), findsOneWidget);

    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Consulta oftalmologista'), findsOneWidget);
  });

  testWidgets('Brazil Dates annual guide opens and switches years',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    await tester.tap(
      find.byKey(const ValueKey<String>('brazil_dates_guide_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Datas do Brasil'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
    expect(find.text('Tiradentes'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('brazil_dates_next_year')),
    );
    await tester.pumpAndSettle();
    expect(find.text('2027'), findsOneWidget);
  });

  testWidgets('Settings handles Backup JSON errors and Update banner/progress',
      (tester) async {
    final release = ReleaseInfo(
      tagName: 'v0.2.0',
      versionName: '0.2.0',
      releaseNotes: 'Melhorias de 120Hz',
      publishedAtUtc: DateTime.utc(2026, 11, 20),
      channel: UpdateChannel.androidApk,
      downloadUrl: Uri.parse('https://example.com/app.apk'),
      assetSizeBytes: 12 * 1024 * 1024,
    );
    final core = FakeCalendariumCore(
      initialUpdateProgress: UpdateProgress(
        status: UpdateStatus.updateAvailable,
        release: release,
      ),
    );
    addTearDown(core.dispose);

    await pumpApp(tester, core, themeMode: ThemeMode.dark);

    // Non-intrusive update banner appears on Calendar tab
    expect(find.byKey(const ValueKey<String>('update_banner')), findsOneWidget);
    await tester.tap(find.text('Ver'));
    await tester.pumpAndSettle();

    // Scroll down in Settings to see Backup and Update card
    final settingsScrollable = find.descendant(
      of: find.byKey(const ValueKey<String>('settings_list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('update_release_card')),
      260,
      scrollable: settingsScrollable,
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('update_release_card')),
      findsOneWidget,
    );
    expect(find.text('Baixar e instalar'), findsOneWidget);

    // Scroll back up to Backup import row and test invalid JSON inline error
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('settings_import_backup')),
      -200,
      scrollable: settingsScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('settings_import_backup')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('backup_import_field')),
      'not-json',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('backup_import_confirm')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'JSON de backup inválido ou corrompido. Nenhum dado foi alterado.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Startup StorageFailure shows clean recovery screen and retries',
      (tester) async {
    final core = FakeCalendariumCore(
      initResult: const Ok<void, CoreFailure>(null),
    );
    addTearDown(core.dispose);

    await pumpApp(
      tester,
      core,
      initialFailure: const StorageFailure(
        code: CoreErrorCode.dbOpenFailed,
        message: 'Banco indisponivel',
      ),
    );

    expect(find.text('Falha ao iniciar o Calendarium'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(core.initCalls, 1);
    expect(find.text('Novembro'), findsOneWidget);
  });

  testWidgets('Wide layout renders split mosaic + day panel without overflow',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    await pumpApp(
      tester,
      core,
      viewport: const Size(800, 900),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Novembro'), findsOneWidget);
    expect(find.text('Dia livre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Calendar semantic zoom transitions Month -> Year -> Decade -> Month',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    // Month -> Year
    await tester.tap(find.byKey(const ValueKey<String>('month_year_selector')));
    await tester.pumpAndSettle();
    expect(find.text('Meses do ano'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('year_month_2026_1')),
        findsOneWidget);

    // Year -> Decade
    await tester.tap(find.byKey(const ValueKey<String>('month_year_selector')));
    await tester.pumpAndSettle();
    expect(find.text('Selecionar ano'), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('decade_year_2028')), findsOneWidget);

    // Decade -> Year (2028) -> Month (Março)
    await tester.tap(find.byKey(const ValueKey<String>('decade_year_2028')));
    await tester.pumpAndSettle();
    expect(find.text('2028'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('year_month_2028_3')));
    await tester.pumpAndSettle();
    expect(find.text('Março'), findsOneWidget);
  });

  testWidgets(
      'Long-press day creates reminder and long-press reminder deletes it',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    // Long press Nov 24 opens Quick-Add sheet directly for Nov 24
    await tester.longPress(
      find.byKey(const ValueKey<String>('day_cell_2026-11-24')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Novo lembrete'), findsOneWidget);
    expect(find.text('24 nov 2026'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('reminder_title_field')),
      'Pagar IPVA',
    );
    await tester
        .tap(find.byKey(const ValueKey<String>('reminder_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Pagar IPVA'), findsOneWidget);

    // Long press reminder card opens delete confirmation dialog
    await tester.longPress(find.text('Pagar IPVA'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir lembrete?'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('confirm_delete_reminder_button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pagar IPVA'), findsNothing);
    expect(find.text('Dia livre'), findsOneWidget);
  });

  testWidgets(
      'Reminders segmented filter, completed toggle, range sheet and Comemorativa badge',
      (tester) async {
    final now = DateTime.utc(2026, 11, 27, 10);
    final core = FakeCalendariumCore(
      initialReminders: <Reminder>[
        Reminder(
          id: 'r-open',
          title: 'Tarefa pendente',
          date: today,
          color: ReminderColorToken.sky,
          createdAtUtc: now,
          updatedAtUtc: now,
        ),
        Reminder(
          id: 'r-done',
          title: 'Tarefa concluída',
          date: today,
          color: ReminderColorToken.sage,
          isCompleted: true,
          createdAtUtc: now,
          updatedAtUtc: now,
        ),
      ],
    );
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    await tester.tap(find.byKey(const ValueKey<String>('nav_reminders')));
    await tester.pumpAndSettle();

    expect(find.text('Tarefa pendente'), findsOneWidget);
    expect(find.text('Tarefa concluída'), findsOneWidget);

    // Toggle hide completed via eye button
    await tester.tap(
      find.byKey(const ValueKey<String>('toggle_completed_button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tarefa pendente'), findsOneWidget);
    expect(find.text('Tarefa concluída'), findsNothing);

    // Open range bottom sheet and switch to full year, then filter Datas to see Comemorativa badge
    await tester.tap(
      find.byKey(const ValueKey<String>('timeline_range_button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Período exibido'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('range_option_currentYear')),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('source_filter_brazilDatesOnly')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tarefa pendente'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey<String>('timeline_search_field')),
      'Mulher',
    );
    await tester.pumpAndSettle();
    expect(find.text('Comemorativa'), findsOneWidget);
    expect(find.text('Data BR'), findsNothing);
  });

  testWidgets('Many reminders (4+) shows +N indicator and Expandir day sheet',
      (tester) async {
    final now = DateTime.utc(2026, 11, 27, 10);
    final core = FakeCalendariumCore(
      initialReminders: <Reminder>[
        for (var i = 1; i <= 5; i++)
          Reminder(
            id: 'many-$i',
            title: 'Compromisso $i',
            date: today,
            color:
                ReminderColorToken.values[i % ReminderColorToken.values.length],
            isCompleted: i == 5,
            createdAtUtc: now,
            updatedAtUtc: now,
          ),
      ],
    );
    addTearDown(core.dispose);

    await pumpApp(tester, core);

    // Grid cell shows +3 for 5 reminders (2 dots + "+3")
    expect(find.text('+3'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('expand_day_button')),
        findsOneWidget);

    // Tap Expandir opens spacious sheet with all 5 items
    await tester.tap(find.byKey(const ValueKey<String>('expand_day_button')));
    await tester.pumpAndSettle();
    expect(find.text('Compromisso 5'), findsWidgets);
  });

  testWidgets(
      'Settings switches app theme mode and shows simplified Updates copy',
      (tester) async {
    final core = FakeCalendariumCore();
    addTearDown(core.dispose);

    // Do not force themeMode override so AppSettings.themeMode drives MaterialApp
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      CalendariumApp(
        core: core,
        todayOverride: today,
        autoCheckUpdates: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('nav_settings')));
    await tester.pumpAndSettle();

    expect(find.text('Aparência'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('theme_mode_dark')));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);

    final settingsScrollable = find.descendant(
      of: find.byKey(const ValueKey<String>('settings_list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Consultar atualizações automaticamente'),
      260,
      scrollable: settingsScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Atualizações'), findsOneWidget);
    expect(find.text('Atualizações (GitHub Releases)'), findsNothing);
  });
}
