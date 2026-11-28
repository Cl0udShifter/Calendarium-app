import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/brazil_dates_engine.dart';
import '../domain/enums.dart';
import '../domain/failures.dart';
import '../domain/local_date.dart';
import '../domain/local_time.dart';
import '../domain/models.dart';
import '../domain/recurrence_engine.dart';
import '../domain/result.dart';

final class ScheduledNotificationItem {
  const ScheduledNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledAt;
  final String payload;
}

abstract interface class NotificationGateway {
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<void> cancelAll();
  Future<void> schedule(ScheduledNotificationItem item);
}

abstract interface class TimezoneProvider {
  Future<String> getLocalTimezoneName();
}

final class DeviceTimezoneProvider implements TimezoneProvider {
  @override
  Future<String> getLocalTimezoneName() => FlutterTimezone.getLocalTimezone();
}

final class FlutterLocalNotificationGateway implements NotificationGateway {
  FlutterLocalNotificationGateway([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'calendarium_reminders';
  static const String _channelName = 'Lembretes e Datas';
  static const String _channelDescription =
      'Notificacoes de lembretes e feriados do Calendarium';

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );
    await _plugin.initialize(initSettings);
  }

  @override
  Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final notifGranted =
          await android?.requestNotificationsPermission() ?? true;
      await android?.requestExactAlarmsPermission();
      return notifGranted;
    }
    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return true;
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> schedule(ScheduledNotificationItem item) async {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _plugin.zonedSchedule(
      item.id,
      item.title,
      item.body,
      item.scheduledAt,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: item.payload,
    );
  }
}

final class ExactAlarmDeniedException implements Exception {
  const ExactAlarmDeniedException(this.message);
  final String message;
}

final class NotificationPermissionDeniedException implements Exception {
  const NotificationPermissionDeniedException(this.message);
  final String message;
}

final class NotificationScheduler {
  NotificationScheduler({
    required NotificationGateway gateway,
    required BrazilDatesEngine brazilDatesEngine,
    TimezoneProvider? timezoneProvider,
    DateTime Function()? clock,
  })  : _gateway = gateway,
        _brazilDatesEngine = brazilDatesEngine,
        _timezoneProvider = timezoneProvider ?? DeviceTimezoneProvider(),
        _clock = clock ?? DateTime.now;

  /// Margem segura abaixo do limite rigido de 64 notificacoes pendentes no iOS.
  static const int maxPendingSlots = 60;
  static const int horizonDays = 365;

  final NotificationGateway _gateway;
  final BrazilDatesEngine _brazilDatesEngine;
  final TimezoneProvider _timezoneProvider;
  final DateTime Function() _clock;

  static bool _tzDatabaseInitialized = false;
  String? _lastKnownTimezone;

  Future<Result<void, CoreFailure>> initialize() async {
    try {
      _ensureTzDatabase();
      await _refreshLocalTimezone();
      await _gateway.initialize();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(
        NotificationFailure(
          code: CoreErrorCode.scheduleFailed,
          message: 'Falha ao inicializar servico de notificacoes: $e',
        ),
      );
    }
  }

  Future<Result<bool, CoreFailure>> requestPermission() async {
    try {
      final granted = await _gateway.requestPermissions();
      if (!granted) {
        return const Err(
          NotificationFailure(
            code: CoreErrorCode.permissionDenied,
            message: 'Permissao de notificacoes negada pelo sistema.',
          ),
        );
      }
      return const Ok(true);
    } on Exception catch (e) {
      return Err(
        NotificationFailure(
          code: CoreErrorCode.permissionDenied,
          message: 'Erro ao solicitar permissao de notificacoes: $e',
        ),
      );
    }
  }

  Future<bool> hasTimezoneChanged() async {
    try {
      final current = await _timezoneProvider.getLocalTimezoneName();
      return _lastKnownTimezone != null && _lastKnownTimezone != current;
    } on Exception {
      return false;
    }
  }

  Future<Result<int, CoreFailure>> rescheduleAll({
    required List<Reminder> reminders,
    required AppSettings settings,
  }) async {
    try {
      _ensureTzDatabase();
      final location = await _refreshLocalTimezone();
      final nowLocal = tz.TZDateTime.from(_clock(), location);
      final items = buildUpcomingSchedule(
        reminders: reminders,
        settings: settings,
        now: nowLocal,
        location: location,
      );

      await _gateway.cancelAll();
      for (final item in items) {
        await _gateway.schedule(item);
      }
      return Ok(items.length);
    } on NotificationPermissionDeniedException catch (e) {
      return Err(
        NotificationFailure(
          code: CoreErrorCode.permissionDenied,
          message: e.message,
        ),
      );
    } on ExactAlarmDeniedException catch (e) {
      return Err(
        NotificationFailure(
          code: CoreErrorCode.exactAlarmDenied,
          message: e.message,
        ),
      );
    } on Exception catch (e) {
      return Err(
        NotificationFailure(
          code: CoreErrorCode.scheduleFailed,
          message: 'Falha ao agendar notificacoes locais: $e',
        ),
      );
    }
  }

  List<ScheduledNotificationItem> buildUpcomingSchedule({
    required List<Reminder> reminders,
    required AppSettings settings,
    required tz.TZDateTime now,
    required tz.Location location,
  }) {
    final today = LocalDate(now.year, now.month, now.day);
    final horizonEnd = today.addDays(horizonDays);
    final candidates = <ScheduledNotificationItem>[];

    for (final reminder in reminders) {
      if (!reminder.notificationsEnabled) continue;
      if (!reminder.isRecurring && reminder.isCompleted) continue;

      final occurrenceDates = RecurrenceEngine.occurrencesInRange(
        reminder,
        today,
        horizonEnd,
      );
      final targetTime = reminder.time ?? settings.defaultAllDayNotifyTime;

      var addedForReminder = 0;
      for (final date in occurrenceDates) {
        if (RecurrenceEngine.isOccurrenceCompleted(reminder, date)) continue;
        final scheduledAt = _toZonedDateTime(date, targetTime, location);
        if (!scheduledAt.isAfter(now)) continue;

        final payload = 'rem:${reminder.id}:${date.toIsoString()}';
        candidates.add(
          ScheduledNotificationItem(
            id: _stableId(payload),
            title: reminder.title,
            body: reminder.notes ??
                (reminder.time == null
                    ? 'Lembrete de dia inteiro'
                    : 'Lembrete as ${targetTime.toIsoString()}'),
            scheduledAt: scheduledAt,
            payload: payload,
          ),
        );
        addedForReminder++;
        if (addedForReminder >= maxPendingSlots) break;
      }
    }

    if (settings.notifyOnBrazilHolidays && settings.showNationalHolidays) {
      final brazilDates = _brazilDatesEngine.getDatesInRange(
        today,
        horizonEnd,
        settings: settings,
      );
      for (final autoDate in brazilDates) {
        if (autoDate.category != AutoDateCategory.nationalHoliday) continue;
        final scheduledAt = _toZonedDateTime(
          autoDate.date,
          settings.defaultAllDayNotifyTime,
          location,
        );
        if (!scheduledAt.isAfter(now)) continue;
        candidates.add(
          ScheduledNotificationItem(
            id: _stableId(autoDate.id),
            title: autoDate.title,
            body: autoDate.description ?? 'Feriado nacional no Brasil',
            scheduledAt: scheduledAt,
            payload: autoDate.id,
          ),
        );
      }
    }

    candidates.sort((a, b) {
      final timeCmp = a.scheduledAt.compareTo(b.scheduledAt);
      if (timeCmp != 0) return timeCmp;
      return a.payload.compareTo(b.payload);
    });

    if (candidates.length > maxPendingSlots) {
      return candidates.sublist(0, maxPendingSlots);
    }
    return candidates;
  }

  static void _ensureTzDatabase() {
    if (!_tzDatabaseInitialized) {
      tz_data.initializeTimeZones();
      _tzDatabaseInitialized = true;
    }
  }

  Future<tz.Location> _refreshLocalTimezone() async {
    String tzName;
    try {
      tzName = await _timezoneProvider.getLocalTimezoneName();
    } on Exception {
      tzName = 'America/Sao_Paulo';
    }

    tz.Location location;
    try {
      location = tz.getLocation(tzName);
    } on tz.LocationNotFoundException {
      tzName = 'America/Sao_Paulo';
      location = tz.getLocation(tzName);
    }
    tz.setLocalLocation(location);
    _lastKnownTimezone = tzName;
    return location;
  }

  static tz.TZDateTime _toZonedDateTime(
    LocalDate date,
    LocalTime time,
    tz.Location location,
  ) {
    return tz.TZDateTime(
      location,
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  static int _stableId(String key) {
    // FNV-1a 32-bit hash clamped to positive signed 31-bit integer.
    var hash = 0x811c9dc5;
    for (var i = 0; i < key.length; i++) {
      hash ^= key.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
