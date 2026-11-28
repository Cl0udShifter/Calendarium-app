enum RecurrenceRule {
  none('none'),
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly');

  const RecurrenceRule(this.wireValue);

  final String wireValue;

  static RecurrenceRule? tryFromWireValue(String value) {
    for (final rule in values) {
      if (rule.wireValue == value) return rule;
    }
    return null;
  }

  static RecurrenceRule fromWireValue(String value) {
    final parsed = tryFromWireValue(value);
    if (parsed == null) {
      throw FormatException('Unknown RecurrenceRule: "$value"');
    }
    return parsed;
  }
}

enum ReminderColorToken {
  coral('coral'),
  amber('amber'),
  sage('sage'),
  sky('sky'),
  indigo('indigo'),
  plum('plum'),
  slate('slate');

  const ReminderColorToken(this.wireValue);

  final String wireValue;

  static ReminderColorToken? tryFromWireValue(String value) {
    for (final token in values) {
      if (token.wireValue == value) return token;
    }
    return null;
  }

  static ReminderColorToken fromWireValue(String value) {
    final parsed = tryFromWireValue(value);
    if (parsed == null) {
      throw FormatException('Unknown ReminderColorToken: "$value"');
    }
    return parsed;
  }
}

enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeMode(this.wireValue);

  final String wireValue;

  static AppThemeMode? tryFromWireValue(String value) {
    for (final mode in values) {
      if (mode.wireValue == value) return mode;
    }
    return null;
  }

  static AppThemeMode fromWireValue(String value) {
    final parsed = tryFromWireValue(value);
    if (parsed == null) {
      throw FormatException('Unknown AppThemeMode: "$value"');
    }
    return parsed;
  }
}

enum AutoDateCategory {
  nationalHoliday,
  optionalPoint,
  commemorative,
}

enum TimelineItemKind {
  userReminder,
  autoBrazilDate,
}

enum UpdateChannel {
  androidApk,
  iosSideStore,
}

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  readyToInstall,
  requiresExternalStore,
  failed,
}
