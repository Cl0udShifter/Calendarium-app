abstract final class CoreErrorCode {
  static const String emptyTitle = 'EMPTY_TITLE';
  static const String titleTooLong = 'TITLE_TOO_LONG';
  static const String notesTooLong = 'NOTES_TOO_LONG';
  static const String invalidDate = 'INVALID_DATE';
  static const String invalidTime = 'INVALID_TIME';

  static const String reminderNotFound = 'REMINDER_NOT_FOUND';

  static const String dbOpenFailed = 'DB_OPEN_FAILED';
  static const String dbReadFailed = 'DB_READ_FAILED';
  static const String dbWriteFailed = 'DB_WRITE_FAILED';
  static const String dbMigrationFailed = 'DB_MIGRATION_FAILED';

  static const String permissionDenied = 'PERMISSION_DENIED';
  static const String exactAlarmDenied = 'EXACT_ALARM_DENIED';
  static const String scheduleFailed = 'SCHEDULE_FAILED';

  static const String invalidJson = 'INVALID_JSON';
  static const String unsupportedSchemaVersion = 'UNSUPPORTED_SCHEMA_VERSION';
  static const String backupIoError = 'BACKUP_IO_ERROR';

  static const String networkUnavailable = 'NETWORK_UNAVAILABLE';
  static const String githubRateLimited = 'GITHUB_RATE_LIMITED';
  static const String assetNotFound = 'ASSET_NOT_FOUND';
  static const String checksumMismatch = 'CHECKSUM_MISMATCH';
  static const String installPermissionDenied = 'INSTALL_PERMISSION_DENIED';
  static const String unsupportedPlatform = 'UNSUPPORTED_PLATFORM';
}

sealed class CoreFailure {
  const CoreFailure({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class ValidationFailure extends CoreFailure {
  const ValidationFailure({
    required this.field,
    required super.code,
    required super.message,
  });

  final String field;
}

final class NotFoundFailure extends CoreFailure {
  const NotFoundFailure({
    required this.entity,
    required this.id,
    required super.code,
    required super.message,
  });

  final String entity;
  final String id;
}

final class StorageFailure extends CoreFailure {
  const StorageFailure({
    required super.code,
    required super.message,
    this.cause,
  });

  final Object? cause;
}

final class NotificationFailure extends CoreFailure {
  const NotificationFailure({
    required super.code,
    required super.message,
  });
}

final class BackupFailure extends CoreFailure {
  const BackupFailure({
    required super.code,
    required super.message,
  });
}

final class UpdateFailure extends CoreFailure {
  const UpdateFailure({
    required super.code,
    required super.message,
  });
}
