import 'dart:convert';

import '../domain/enums.dart';
import '../domain/failures.dart';
import '../domain/local_date.dart';
import '../domain/local_time.dart';
import '../domain/models.dart';
import '../domain/reminder_validator.dart';
import '../domain/result.dart';

abstract final class BackupCodec {
  static String encode(BackupBundle bundle) {
    final payload = <String, Object?>{
      'schemaVersion': bundle.schemaVersion,
      'exportedAtUtc': bundle.exportedAtUtc.toUtc().toIso8601String(),
      'appVersion': bundle.appVersion,
      'settings': _encodeSettings(bundle.settings),
      'reminders': bundle.reminders.map(_encodeReminder).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Result<BackupBundle, CoreFailure> decode(String jsonPayload) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonPayload);
    } on FormatException {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Arquivo de backup invalido ou corrompido.',
        ),
      );
    }

    if (decoded is! Map<String, Object?>) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Estrutura raiz do backup deve ser um objeto JSON.',
        ),
      );
    }

    final schemaVersion = decoded['schemaVersion'];
    if (schemaVersion is! int) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Campo schemaVersion ausente ou invalido.',
        ),
      );
    }
    if (schemaVersion != BackupBundle.currentSchemaVersion) {
      return Err(
        BackupFailure(
          code: CoreErrorCode.unsupportedSchemaVersion,
          message: 'Versao de schema de backup nao suportada: $schemaVersion.',
        ),
      );
    }

    final exportedAtRaw = decoded['exportedAtUtc'];
    final appVersion = decoded['appVersion'];
    final settingsRaw = decoded['settings'];
    final remindersRaw = decoded['reminders'];

    if (exportedAtRaw is! String ||
        appVersion is! String ||
        settingsRaw is! Map<String, Object?> ||
        remindersRaw is! List<Object?>) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Campos obrigatorios do backup estao ausentes ou invalidos.',
        ),
      );
    }

    final exportedAtUtc = DateTime.tryParse(exportedAtRaw)?.toUtc();
    if (exportedAtUtc == null) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Data exportedAtUtc invalida no backup.',
        ),
      );
    }

    final settingsResult = _decodeSettings(settingsRaw);
    if (settingsResult case Err<AppSettings, CoreFailure>(failure: final f)) {
      return Err(f);
    }
    final settings = (settingsResult as Ok<AppSettings, CoreFailure>).value;

    final reminders = <Reminder>[];
    for (final entry in remindersRaw) {
      if (entry is! Map<String, Object?>) {
        return const Err(
          BackupFailure(
            code: CoreErrorCode.invalidJson,
            message: 'Item invalido na lista de lembretes do backup.',
          ),
        );
      }
      final remResult = _decodeReminder(entry);
      if (remResult case Err<Reminder, CoreFailure>(failure: final f)) {
        return Err(f);
      }
      reminders.add((remResult as Ok<Reminder, CoreFailure>).value);
    }

    return Ok(
      BackupBundle(
        schemaVersion: schemaVersion,
        exportedAtUtc: exportedAtUtc,
        appVersion: appVersion,
        settings: settings,
        reminders: reminders,
      ),
    );
  }

  static Map<String, Object?> _encodeSettings(AppSettings settings) {
    return <String, Object?>{
      'defaultAllDayNotifyTime': settings.defaultAllDayNotifyTime.toIsoString(),
      'weekStartsOnMonday': settings.weekStartsOnMonday,
      'showNationalHolidays': settings.showNationalHolidays,
      'showOptionalPoints': settings.showOptionalPoints,
      'showCommemorativeDates': settings.showCommemorativeDates,
      'notifyOnBrazilHolidays': settings.notifyOnBrazilHolidays,
      'autoCheckUpdatesOnLaunch': settings.autoCheckUpdatesOnLaunch,
      'skippedReleaseTag': settings.skippedReleaseTag,
      'themeMode': settings.themeMode.wireValue,
    };
  }

  static Result<AppSettings, CoreFailure> _decodeSettings(
    Map<String, Object?> map,
  ) {
    final defaultTimeRaw = map['defaultAllDayNotifyTime'];
    final defaultTime =
        defaultTimeRaw is String ? LocalTime.tryParse(defaultTimeRaw) : null;
    if (defaultTime == null) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Horario padrao de notificacao invalido no backup.',
        ),
      );
    }

    final weekStartsOnMonday = map['weekStartsOnMonday'];
    final showNationalHolidays = map['showNationalHolidays'];
    final showOptionalPoints = map['showOptionalPoints'];
    final showCommemorativeDates = map['showCommemorativeDates'];
    final notifyOnBrazilHolidays = map['notifyOnBrazilHolidays'];
    final autoCheckUpdatesOnLaunch = map['autoCheckUpdatesOnLaunch'];
    final skippedReleaseTag = map['skippedReleaseTag'];
    final themeModeRaw = map['themeMode'];

    if (weekStartsOnMonday is! bool ||
        showNationalHolidays is! bool ||
        showOptionalPoints is! bool ||
        showCommemorativeDates is! bool ||
        notifyOnBrazilHolidays is! bool ||
        autoCheckUpdatesOnLaunch is! bool ||
        (skippedReleaseTag != null && skippedReleaseTag is! String) ||
        (themeModeRaw != null && themeModeRaw is! String)) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Configuracoes invalidas no arquivo de backup.',
        ),
      );
    }

    final themeMode = themeModeRaw == null
        ? AppThemeMode.system
        : AppThemeMode.tryFromWireValue(themeModeRaw as String);
    if (themeMode == null) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Modo de tema invalido no arquivo de backup.',
        ),
      );
    }

    return Ok(
      AppSettings(
        defaultAllDayNotifyTime: defaultTime,
        weekStartsOnMonday: weekStartsOnMonday,
        showNationalHolidays: showNationalHolidays,
        showOptionalPoints: showOptionalPoints,
        showCommemorativeDates: showCommemorativeDates,
        notifyOnBrazilHolidays: notifyOnBrazilHolidays,
        autoCheckUpdatesOnLaunch: autoCheckUpdatesOnLaunch,
        skippedReleaseTag: skippedReleaseTag as String?,
        themeMode: themeMode,
      ),
    );
  }

  static Map<String, Object?> _encodeReminder(Reminder reminder) {
    return <String, Object?>{
      'id': reminder.id,
      'title': reminder.title,
      'notes': reminder.notes,
      'date': reminder.date.toIsoString(),
      'time': reminder.time?.toIsoString(),
      'recurrence': reminder.recurrence.wireValue,
      'color': reminder.color.wireValue,
      'notificationsEnabled': reminder.notificationsEnabled,
      'isCompleted': reminder.isCompleted,
      'lastCompletedOccurrenceDate':
          reminder.lastCompletedOccurrenceDate?.toIsoString(),
      'createdAtUtc': reminder.createdAtUtc.toUtc().toIso8601String(),
      'updatedAtUtc': reminder.updatedAtUtc.toUtc().toIso8601String(),
    };
  }

  static Result<Reminder, CoreFailure> _decodeReminder(
    Map<String, Object?> map,
  ) {
    final id = map['id'];
    final title = map['title'];
    final notes = map['notes'];
    final dateRaw = map['date'];
    final timeRaw = map['time'];
    final recurrenceRaw = map['recurrence'];
    final colorRaw = map['color'];
    final notificationsEnabled = map['notificationsEnabled'];
    final isCompleted = map['isCompleted'];
    final lastCompletedRaw = map['lastCompletedOccurrenceDate'];
    final createdAtRaw = map['createdAtUtc'];
    final updatedAtRaw = map['updatedAtUtc'];

    if (id is! String ||
        id.trim().isEmpty ||
        title is! String ||
        (notes != null && notes is! String) ||
        dateRaw is! String ||
        (timeRaw != null && timeRaw is! String) ||
        recurrenceRaw is! String ||
        colorRaw is! String ||
        notificationsEnabled is! bool ||
        isCompleted is! bool ||
        (lastCompletedRaw != null && lastCompletedRaw is! String) ||
        createdAtRaw is! String ||
        updatedAtRaw is! String) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Campos de lembrete invalidos no backup.',
        ),
      );
    }

    final textCheck = ReminderValidator.validateText(
      title: title,
      notes: notes as String?,
    );
    if (textCheck is Err<SanitizedReminderText, CoreFailure>) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Titulo ou notas de lembrete invalidos no backup.',
        ),
      );
    }
    final sanitized =
        (textCheck as Ok<SanitizedReminderText, CoreFailure>).value;

    final date = LocalDate.tryParse(dateRaw);
    final time = timeRaw == null ? null : LocalTime.tryParse(timeRaw as String);
    final recurrence = RecurrenceRule.tryFromWireValue(recurrenceRaw);
    final color = ReminderColorToken.tryFromWireValue(colorRaw);
    final lastCompleted = lastCompletedRaw == null
        ? null
        : LocalDate.tryParse(lastCompletedRaw as String);
    final createdAtUtc = DateTime.tryParse(createdAtRaw)?.toUtc();
    final updatedAtUtc = DateTime.tryParse(updatedAtRaw)?.toUtc();

    if (date == null ||
        (timeRaw != null && time == null) ||
        recurrence == null ||
        color == null ||
        (lastCompletedRaw != null && lastCompleted == null) ||
        createdAtUtc == null ||
        updatedAtUtc == null) {
      return const Err(
        BackupFailure(
          code: CoreErrorCode.invalidJson,
          message: 'Data, hora ou enum invalido em um lembrete do backup.',
        ),
      );
    }

    return Ok(
      Reminder(
        id: id,
        title: sanitized.title,
        notes: sanitized.notes,
        date: date,
        time: time,
        recurrence: recurrence,
        color: color,
        notificationsEnabled: notificationsEnabled,
        isCompleted: isCompleted,
        lastCompletedOccurrenceDate: lastCompleted,
        createdAtUtc: createdAtUtc,
        updatedAtUtc: updatedAtUtc,
      ),
    );
  }
}
