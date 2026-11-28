import '../../core/calendarium_core.dart';

abstract final class CalendariumFormat {
  static const List<String> _monthsFull = <String>[
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static const List<String> _monthsShort = <String>[
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];

  // Indexed by ISO weekday (1 = Monday .. 7 = Sunday)
  static const List<String> _weekdaysShort = <String>[
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  static String monthFull(int month) => _monthsFull[month - 1];
  static String monthShort(int month) => _monthsShort[month - 1];

  /// ISO weekday: 1 = Monday .. 7 = Sunday.
  static String weekdayShort(int isoWeekday) => _weekdaysShort[isoWeekday - 1];

  static List<String> weekdayLetters({required bool startsOnMonday}) {
    if (startsOnMonday) {
      return const <String>['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
    }
    return const <String>['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
  }

  static String dayHeading(LocalDate date, {required LocalDate today}) {
    final base =
        '${weekdayShort(date.weekday)}, ${date.day} ${monthShort(date.month)}';
    if (date == today) return '$base (Hoje)';
    if (date == today.addDays(1)) return '$base (Amanhã)';
    if (date == today.addDays(-1)) return '$base (Ontem)';
    if (date.year != today.year) return '$base ${date.year}';
    return base;
  }

  static String shortDate(LocalDate date) {
    final d = date.day.toString().padLeft(2, '0');
    return '$d ${monthShort(date.month)} ${date.year}';
  }

  static String compactDayMonth(LocalDate date) {
    final d = date.day.toString().padLeft(2, '0');
    return '$d ${monthShort(date.month)}';
  }

  static String countdown(LocalDate target, LocalDate today) {
    final diff = target.daysSince(today);
    if (diff == 0) return 'Hoje';
    if (diff == 1) return 'Amanhã';
    if (diff == -1) return 'Ontem';
    if (diff > 1) return 'em $diff dias';
    return 'há ${diff.abs()} dias';
  }

  static String recurrenceLabel(RecurrenceRule rule) {
    return switch (rule) {
      RecurrenceRule.none => 'Não repete',
      RecurrenceRule.daily => 'Diário',
      RecurrenceRule.weekly => 'Semanal',
      RecurrenceRule.monthly => 'Mensal',
      RecurrenceRule.yearly => 'Anual',
    };
  }

  static String autoCategoryBadge(AutoDateCategory category) {
    return switch (category) {
      AutoDateCategory.nationalHoliday => 'Feriado',
      AutoDateCategory.optionalPoint => 'Facultativo',
      AutoDateCategory.commemorative => 'Comemorativa',
    };
  }

  static String themeModeLabel(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => 'Sistema',
      AppThemeMode.light => 'Claro',
      AppThemeMode.dark => 'Escuro',
    };
  }

  static String autoCategoryFull(AutoDateCategory category) {
    return switch (category) {
      AutoDateCategory.nationalHoliday => 'Feriado nacional',
      AutoDateCategory.optionalPoint => 'Ponto facultativo',
      AutoDateCategory.commemorative => 'Data comemorativa',
    };
  }

  static String colorTokenLabel(ReminderColorToken token) {
    return switch (token) {
      ReminderColorToken.coral => 'Coral',
      ReminderColorToken.amber => 'Âmbar',
      ReminderColorToken.sage => 'Sálvia',
      ReminderColorToken.sky => 'Petróleo',
      ReminderColorToken.indigo => 'Índigo',
      ReminderColorToken.plum => 'Ameixa',
      ReminderColorToken.slate => 'Ardósia',
    };
  }

  static String bytesLabel(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  static String failureMessage(CoreFailure failure) {
    return switch (failure) {
      ValidationFailure(code: CoreErrorCode.emptyTitle) =>
        'Digite um título para o lembrete.',
      ValidationFailure(code: CoreErrorCode.titleTooLong) =>
        'O título pode ter no máximo 120 caracteres.',
      ValidationFailure(code: CoreErrorCode.notesTooLong) =>
        'As notas podem ter no máximo 500 caracteres.',
      ValidationFailure() => failure.message,
      NotFoundFailure() => 'Este lembrete não existe mais.',
      StorageFailure() =>
        'Não foi possível acessar o banco local (${failure.code}). Tente novamente.',
      NotificationFailure(code: CoreErrorCode.permissionDenied) =>
        'Permissão de notificação negada. Ative alertas nos ajustes.',
      NotificationFailure(code: CoreErrorCode.exactAlarmDenied) =>
        'Alarme exato não autorizado no Android. O lembrete foi salvo sem alerta exato.',
      NotificationFailure() =>
        'Não foi possível agendar o alerta (${failure.code}).',
      BackupFailure(code: CoreErrorCode.invalidJson) =>
        'JSON de backup inválido ou corrompido. Nenhum dado foi alterado.',
      BackupFailure(code: CoreErrorCode.unsupportedSchemaVersion) =>
        'Versão de backup não suportada por esta versão do app.',
      BackupFailure() => failure.message,
      UpdateFailure(code: CoreErrorCode.networkUnavailable) =>
        'Sem conexão para consultar o GitHub Releases.',
      UpdateFailure(code: CoreErrorCode.githubRateLimited) =>
        'Limite de consultas do GitHub atingido. Tente novamente mais tarde.',
      UpdateFailure(code: CoreErrorCode.checksumMismatch) =>
        'Falha na verificação SHA-256 do instalador. Download descartado por segurança.',
      UpdateFailure(code: CoreErrorCode.installPermissionDenied) =>
        'Autorize a instalação de apps desconhecidos para concluir a atualização.',
      UpdateFailure() => failure.message,
    };
  }
}
