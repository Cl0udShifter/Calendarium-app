import 'enums.dart';
import 'failures.dart';
import 'local_date.dart';
import 'local_time.dart';

const Object _sentinel = Object();

final class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    this.notes,
    required this.date,
    this.time,
    this.recurrence = RecurrenceRule.none,
    this.color = ReminderColorToken.sky,
    this.notificationsEnabled = true,
    this.isCompleted = false,
    this.lastCompletedOccurrenceDate,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  final String id;
  final String title;
  final String? notes;
  final LocalDate date;
  final LocalTime? time;
  final RecurrenceRule recurrence;
  final ReminderColorToken color;
  final bool notificationsEnabled;
  final bool isCompleted;
  final LocalDate? lastCompletedOccurrenceDate;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  bool get isRecurring => recurrence != RecurrenceRule.none;

  Reminder copyWith({
    String? id,
    String? title,
    Object? notes = _sentinel,
    LocalDate? date,
    Object? time = _sentinel,
    RecurrenceRule? recurrence,
    ReminderColorToken? color,
    bool? notificationsEnabled,
    bool? isCompleted,
    Object? lastCompletedOccurrenceDate = _sentinel,
    DateTime? createdAtUtc,
    DateTime? updatedAtUtc,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: identical(notes, _sentinel) ? this.notes : notes as String?,
      date: date ?? this.date,
      time: identical(time, _sentinel) ? this.time : time as LocalTime?,
      recurrence: recurrence ?? this.recurrence,
      color: color ?? this.color,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isCompleted: isCompleted ?? this.isCompleted,
      lastCompletedOccurrenceDate:
          identical(lastCompletedOccurrenceDate, _sentinel)
              ? this.lastCompletedOccurrenceDate
              : lastCompletedOccurrenceDate as LocalDate?,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Reminder &&
            other.id == id &&
            other.title == title &&
            other.notes == notes &&
            other.date == date &&
            other.time == time &&
            other.recurrence == recurrence &&
            other.color == color &&
            other.notificationsEnabled == notificationsEnabled &&
            other.isCompleted == isCompleted &&
            other.lastCompletedOccurrenceDate == lastCompletedOccurrenceDate &&
            other.createdAtUtc == createdAtUtc &&
            other.updatedAtUtc == updatedAtUtc);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        notes,
        date,
        time,
        recurrence,
        color,
        notificationsEnabled,
        isCompleted,
        lastCompletedOccurrenceDate,
        createdAtUtc,
        updatedAtUtc,
      );
}

final class AutoBrazilDate {
  const AutoBrazilDate({
    required this.id,
    required this.title,
    required this.date,
    required this.category,
    required this.isMovable,
    this.description,
  });

  final String id;
  final String title;
  final LocalDate date;
  final AutoDateCategory category;
  final bool isMovable;
  final String? description;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AutoBrazilDate &&
            other.id == id &&
            other.title == title &&
            other.date == date &&
            other.category == category &&
            other.isMovable == isMovable &&
            other.description == description);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        date,
        category,
        isMovable,
        description,
      );
}

final class AppSettings {
  const AppSettings({
    this.defaultAllDayNotifyTime = LocalTime.defaultAllDay,
    this.weekStartsOnMonday = false,
    this.showNationalHolidays = true,
    this.showOptionalPoints = true,
    this.showCommemorativeDates = true,
    this.notifyOnBrazilHolidays = false,
    this.autoCheckUpdatesOnLaunch = true,
    this.skippedReleaseTag,
    this.themeMode = AppThemeMode.system,
  });

  final LocalTime defaultAllDayNotifyTime;
  final bool weekStartsOnMonday;
  final bool showNationalHolidays;
  final bool showOptionalPoints;
  final bool showCommemorativeDates;
  final bool notifyOnBrazilHolidays;
  final bool autoCheckUpdatesOnLaunch;
  final String? skippedReleaseTag;
  final AppThemeMode themeMode;

  AppSettings copyWith({
    LocalTime? defaultAllDayNotifyTime,
    bool? weekStartsOnMonday,
    bool? showNationalHolidays,
    bool? showOptionalPoints,
    bool? showCommemorativeDates,
    bool? notifyOnBrazilHolidays,
    bool? autoCheckUpdatesOnLaunch,
    Object? skippedReleaseTag = _sentinel,
    AppThemeMode? themeMode,
  }) {
    return AppSettings(
      defaultAllDayNotifyTime:
          defaultAllDayNotifyTime ?? this.defaultAllDayNotifyTime,
      weekStartsOnMonday: weekStartsOnMonday ?? this.weekStartsOnMonday,
      showNationalHolidays: showNationalHolidays ?? this.showNationalHolidays,
      showOptionalPoints: showOptionalPoints ?? this.showOptionalPoints,
      showCommemorativeDates:
          showCommemorativeDates ?? this.showCommemorativeDates,
      notifyOnBrazilHolidays:
          notifyOnBrazilHolidays ?? this.notifyOnBrazilHolidays,
      autoCheckUpdatesOnLaunch:
          autoCheckUpdatesOnLaunch ?? this.autoCheckUpdatesOnLaunch,
      skippedReleaseTag: identical(skippedReleaseTag, _sentinel)
          ? this.skippedReleaseTag
          : skippedReleaseTag as String?,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AppSettings &&
            other.defaultAllDayNotifyTime == defaultAllDayNotifyTime &&
            other.weekStartsOnMonday == weekStartsOnMonday &&
            other.showNationalHolidays == showNationalHolidays &&
            other.showOptionalPoints == showOptionalPoints &&
            other.showCommemorativeDates == showCommemorativeDates &&
            other.notifyOnBrazilHolidays == notifyOnBrazilHolidays &&
            other.autoCheckUpdatesOnLaunch == autoCheckUpdatesOnLaunch &&
            other.skippedReleaseTag == skippedReleaseTag &&
            other.themeMode == themeMode);
  }

  @override
  int get hashCode => Object.hash(
        defaultAllDayNotifyTime,
        weekStartsOnMonday,
        showNationalHolidays,
        showOptionalPoints,
        showCommemorativeDates,
        notifyOnBrazilHolidays,
        autoCheckUpdatesOnLaunch,
        skippedReleaseTag,
        themeMode,
      );
}

final class CalendarDayMarker {
  const CalendarDayMarker({
    required this.color,
    required this.isCompleted,
  });

  final ReminderColorToken color;
  final bool isCompleted;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CalendarDayMarker &&
            other.color == color &&
            other.isCompleted == isCompleted);
  }

  @override
  int get hashCode => Object.hash(color, isCompleted);
}

final class CalendarDaySummary {
  const CalendarDaySummary({
    required this.date,
    required this.reminderColors,
    this.reminderMarkers = const <CalendarDayMarker>[],
    required this.reminderCount,
    int? pendingReminderCount,
    this.completedReminderCount = 0,
    required this.hasNationalHoliday,
    required this.hasOptionalPoint,
    required this.hasCommemorativeDate,
  }) : pendingReminderCount = pendingReminderCount ?? reminderCount;

  final LocalDate date;
  final List<ReminderColorToken> reminderColors;
  final List<CalendarDayMarker> reminderMarkers;
  final int reminderCount;
  final int pendingReminderCount;
  final int completedReminderCount;
  final bool hasNationalHoliday;
  final bool hasOptionalPoint;
  final bool hasCommemorativeDate;
}

final class CalendarMonthData {
  const CalendarMonthData({
    required this.year,
    required this.month,
    required this.days,
  });

  final int year;
  final int month;
  final Map<LocalDate, CalendarDaySummary> days;
}

final class TimelineOccurrence {
  const TimelineOccurrence({
    required this.occurrenceId,
    required this.kind,
    required this.date,
    this.time,
    required this.title,
    this.subtitle,
    this.color,
    this.autoCategory,
    required this.isCompleted,
    required this.isRecurring,
    this.sourceReminderId,
  });

  final String occurrenceId;
  final TimelineItemKind kind;
  final LocalDate date;
  final LocalTime? time;
  final String title;
  final String? subtitle;
  final ReminderColorToken? color;
  final AutoDateCategory? autoCategory;
  final bool isCompleted;
  final bool isRecurring;
  final String? sourceReminderId;
}

final class CreateReminderInput {
  const CreateReminderInput({
    required this.title,
    required this.date,
    this.time,
    this.notes,
    this.recurrence = RecurrenceRule.none,
    this.color = ReminderColorToken.sky,
    this.notificationsEnabled = true,
  });

  final String title;
  final LocalDate date;
  final LocalTime? time;
  final String? notes;
  final RecurrenceRule recurrence;
  final ReminderColorToken color;
  final bool notificationsEnabled;
}

final class UpdateReminderInput {
  const UpdateReminderInput({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.notes,
    required this.recurrence,
    required this.color,
    required this.notificationsEnabled,
  });

  final String id;
  final String title;
  final LocalDate date;
  final LocalTime? time;
  final String? notes;
  final RecurrenceRule recurrence;
  final ReminderColorToken color;
  final bool notificationsEnabled;
}

final class TimelineFilter {
  const TimelineFilter({
    required this.fromDate,
    required this.toDate,
    this.includeCompleted = true,
    this.includeUserReminders = true,
    this.includeAutoBrazilDates = true,
    this.searchQuery,
  });

  final LocalDate fromDate;
  final LocalDate toDate;
  final bool includeCompleted;
  final bool includeUserReminders;
  final bool includeAutoBrazilDates;
  final String? searchQuery;
}

final class ReleaseInfo {
  const ReleaseInfo({
    required this.tagName,
    required this.versionName,
    required this.releaseNotes,
    required this.publishedAtUtc,
    required this.channel,
    required this.downloadUrl,
    this.assetSizeBytes,
    this.sha256,
    this.sideStoreSourceUrl,
  });

  final String tagName;
  final String versionName;
  final String releaseNotes;
  final DateTime publishedAtUtc;
  final UpdateChannel channel;
  final Uri downloadUrl;
  final int? assetSizeBytes;
  final String? sha256;
  final Uri? sideStoreSourceUrl;
}

final class UpdateProgress {
  const UpdateProgress({
    required this.status,
    this.bytesReceived = 0,
    this.totalBytes,
    this.localFilePath,
    this.release,
    this.failure,
  });

  static const UpdateProgress idle = UpdateProgress(status: UpdateStatus.idle);

  final UpdateStatus status;
  final int bytesReceived;
  final int? totalBytes;
  final String? localFilePath;
  final ReleaseInfo? release;
  final CoreFailure? failure;
}

final class BackupBundle {
  const BackupBundle({
    required this.schemaVersion,
    required this.exportedAtUtc,
    required this.appVersion,
    required this.settings,
    required this.reminders,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime exportedAtUtc;
  final String appVersion;
  final AppSettings settings;
  final List<Reminder> reminders;
}

final class ImportBackupReport {
  const ImportBackupReport({
    required this.importedCount,
    required this.skippedCount,
    required this.replacedExisting,
  });

  final int importedCount;
  final int skippedCount;
  final bool replacedExisting;
}
