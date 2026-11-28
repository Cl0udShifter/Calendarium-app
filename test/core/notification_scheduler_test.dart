import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/domain/brazil_dates_engine.dart';
import 'package:calendarium_app/core/services/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakeNotificationGateway implements NotificationGateway {
  bool initialized = false;
  bool grantPermission = true;
  int cancelAllCalls = 0;
  Exception? scheduleError;
  final List<ScheduledNotificationItem> scheduled =
      <ScheduledNotificationItem>[];

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<bool> requestPermissions() async => grantPermission;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }

  @override
  Future<void> schedule(ScheduledNotificationItem item) async {
    if (scheduleError != null) throw scheduleError!;
    scheduled.add(item);
  }
}

final class FakeTimezoneProvider implements TimezoneProvider {
  FakeTimezoneProvider(this.timezoneName);
  String timezoneName;

  @override
  Future<String> getLocalTimezoneName() async => timezoneName;
}

void main() {
  late FakeNotificationGateway gateway;
  late FakeTimezoneProvider tzProvider;
  late NotificationScheduler scheduler;
  late DateTime fakeNow;

  setUp(() {
    gateway = FakeNotificationGateway();
    tzProvider = FakeTimezoneProvider('America/Sao_Paulo');
    fakeNow = DateTime.utc(2026, 3, 1, 11, 0); // 08:00 in America/Sao_Paulo
    scheduler = NotificationScheduler(
      gateway: gateway,
      brazilDatesEngine: BrazilDatesEngine(),
      timezoneProvider: tzProvider,
      clock: () => fakeNow,
    );
  });

  test('schedules all-day reminder using defaultAllDayNotifyTime', () async {
    final reminder = Reminder(
      id: 'all-day',
      title: 'Consulta',
      date: LocalDate(2026, 3, 1),
      createdAtUtc: fakeNow,
      updatedAtUtc: fakeNow,
    );

    final res = await scheduler.rescheduleAll(
      reminders: <Reminder>[reminder],
      settings: AppSettings(defaultAllDayNotifyTime: LocalTime(9, 30)),
    );

    expect(res.valueOrNull, 1);
    expect(gateway.scheduled.length, 1);
    expect(gateway.scheduled.first.scheduledAt.hour, 9);
    expect(gateway.scheduled.first.scheduledAt.minute, 30);
    expect(
        gateway.scheduled.first.scheduledAt.location.name, 'America/Sao_Paulo');
  });

  test('enforces strict 60-slot rolling cap under iOS 64 limit', () async {
    final daily = Reminder(
      id: 'daily-1',
      title: 'Tomar agua',
      date: LocalDate(2026, 3, 1),
      time: LocalTime(10, 0),
      recurrence: RecurrenceRule.daily,
      createdAtUtc: fakeNow,
      updatedAtUtc: fakeNow,
    );

    final res = await scheduler.rescheduleAll(
      reminders: <Reminder>[daily],
      settings: const AppSettings(),
    );

    expect(res.isOk, isTrue);
    expect(res.valueOrNull, NotificationScheduler.maxPendingSlots);
    expect(gateway.scheduled.length, 60);
  });

  test('schedules Brazil national holidays only when opted in', () async {
    final offRes = await scheduler.rescheduleAll(
      reminders: const <Reminder>[],
      settings: const AppSettings(notifyOnBrazilHolidays: false),
    );
    expect(offRes.valueOrNull, 0);

    final onRes = await scheduler.rescheduleAll(
      reminders: const <Reminder>[],
      settings: const AppSettings(notifyOnBrazilHolidays: true),
    );
    expect(onRes.valueOrNull, greaterThan(0));
    expect(
      gateway.scheduled.every((item) => item.payload.startsWith('br:')),
      isTrue,
    );
  });

  test('detects timezone changes and maps permission/exact alarm errors',
      () async {
    await scheduler.initialize();
    expect(await scheduler.hasTimezoneChanged(), isFalse);

    tzProvider.timezoneName = 'America/Manaus';
    expect(await scheduler.hasTimezoneChanged(), isTrue);

    gateway.grantPermission = false;
    final permRes = await scheduler.requestPermission();
    expect(permRes.failureOrNull?.code, CoreErrorCode.permissionDenied);

    gateway.scheduleError = const ExactAlarmDeniedException('denied');
    final reminder = Reminder(
      id: 'r1',
      title: 'Teste',
      date: LocalDate(2026, 3, 2),
      createdAtUtc: fakeNow,
      updatedAtUtc: fakeNow,
    );
    final exactRes = await scheduler.rescheduleAll(
      reminders: <Reminder>[reminder],
      settings: const AppSettings(),
    );
    expect(exactRes.failureOrNull?.code, CoreErrorCode.exactAlarmDenied);
  });
}
