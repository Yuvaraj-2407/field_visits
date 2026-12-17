import 'package:bloc_test/bloc_test.dart';
import 'package:field_visits/core/notifications/notification_service.dart';
import 'package:field_visits/features/settings/data/models/app_settings_model.dart';
import 'package:field_visits/features/settings/domain/entities/app_settings.dart';
import 'package:field_visits/features/settings/domain/repositories/settings_repository.dart';
import 'package:field_visits/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemorySettingsRepository implements SettingsRepository {
  AppSettings saved = const AppSettings();

  @override
  AppSettings get current => saved;

  @override
  Future<void> save(AppSettings settings) async => saved = settings;
}

/// Records what would be scheduled instead of talking to the OS.
class _FakeNotifications implements NotificationService {
  _FakeNotifications() : grant = true;

  bool grant;
  final Map<int, String> scheduled = {};
  final Map<int, DateTime> scheduledAt = {};
  @override
  final tapped = ValueNotifier<NotificationTarget?>(null);
  final List<int> shown = [];

  @override
  bool get canShow => true;
  @override
  bool get canSchedule => true;
  @override
  Future<void> init() async {}
  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    prompts++;
    return grant ? NotificationPermissionStatus.granted : NotificationPermissionStatus.denied;
  }

  int prompts = 0;

  @override
  Future<void> openSystemSettings() async {}
  @override
  Future<void> showNow({required int id, required String title, required String body}) async =>
      shown.add(id);
  @override
  Future<void> scheduleOnce({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    scheduled[id] = title;
    scheduledAt[id] = at;
  }
  @override
  Future<void> scheduleWeekly({
    required int id,
    required int weekday,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async =>
      scheduled[id] = title;
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
}

void main() {
  final now = DateTime(2026, 12, 17, 10); // Thursday

  late _MemorySettingsRepository repository;
  late _FakeNotifications notifications;

  SettingsCubit build() => SettingsCubit(
        repository: repository,
        notifications: notifications,
        loadAppVersion: () async => '1.0.0 (1)',
        clock: () => now,
      );

  setUp(() {
    repository = _MemorySettingsRepository();
    notifications = _FakeNotifications();
  });

  group('AppSettingsModel', () {
    test('round-trips every field', () {
      final settings = AppSettings(
        theme: ThemePreference.dark,
        language: AppLanguage.tamil,
        accent: AccentColor.teal,
        reminders: ReminderSettings(
          dailyEnabled: true,
          hour: 18,
          minute: 30,
          weekdays: const [1, 3, 5],
          uploadAlertsEnabled: true,
          tomorrowReminderAt: DateTime(2026, 12, 18, 9),
        ),
      );

      expect(AppSettingsModel.fromJson(AppSettingsModel.toJson(settings)), settings);
    });

    test('unknown or broken values fall back to defaults', () {
      final settings = AppSettingsModel.fromJson({
        'theme': 'neon',
        'language': 42,
        'weekdays': [0, 9, 'x'],
      });

      expect(settings.theme, ThemePreference.system);
      expect(settings.language, AppLanguage.english);
      expect(settings.reminders.weekdays, const ReminderSettings().weekdays);
    });
  });

  group('SettingsCubit', () {
    test('turning on the daily reminder schedules one per selected day', () async {
      final cubit = build();

      await cubit.setDailyReminder(true);

      final days = cubit.state.settings.reminders.weekdays;
      expect(
        notifications.scheduled.keys,
        unorderedEquals(days.map((d) => NotificationIds.dailyBase + d)),
      );
      expect(repository.saved.reminders.dailyEnabled, isTrue);
      await cubit.close();
    });

    test('if permission is denied the reminder stays off', () async {
      notifications.grant = false;
      final cubit = build();

      await cubit.setDailyReminder(true);

      expect(cubit.state.settings.reminders.dailyEnabled, isFalse);
      expect(cubit.state.permissionDenied, isTrue);
      expect(notifications.scheduled, isEmpty);
      await cubit.close();
    });

    test('the last selected weekday cannot be removed', () async {
      repository.saved = const AppSettings(reminders: ReminderSettings(weekdays: [1]));
      final cubit = build();

      await cubit.toggleWeekday(1);

      expect(cubit.state.settings.reminders.weekdays, [1]);
      await cubit.close();
    });

    test('remind me tomorrow uses the reminder time, tomorrow', () async {
      repository.saved = const AppSettings(reminders: ReminderSettings(hour: 8, minute: 15));
      final cubit = build();

      await cubit.scheduleTomorrowReminder();

      expect(cubit.state.settings.reminders.tomorrowReminderAt, DateTime(2026, 12, 18, 8, 15));
      expect(notifications.scheduled.containsKey(NotificationIds.tomorrow), isTrue);

      await cubit.cancelTomorrowReminder();
      expect(cubit.state.settings.reminders.tomorrowReminderAt, isNull);
      expect(notifications.scheduled.containsKey(NotificationIds.tomorrow), isFalse);
      await cubit.close();
    });

    test('upload alert is scheduled while visits wait, cancelled once all upload', () async {
      repository.saved = const AppSettings(
        reminders: ReminderSettings(uploadAlertsEnabled: true),
      );
      final cubit = build();

      await cubit.onSyncFinished(3);
      expect(notifications.scheduled.containsKey(NotificationIds.uploadAlert), isTrue);

      await cubit.onSyncFinished(0);
      expect(notifications.scheduled.containsKey(NotificationIds.uploadAlert), isFalse);
      await cubit.close();
    });

    test('retries do not push the upload alert back', () async {
      repository.saved = const AppSettings(
        reminders: ReminderSettings(uploadAlertsEnabled: true),
      );
      final cubit = build();

      await cubit.onSyncFinished(1, waitingSince: DateTime(2026, 12, 17, 9, 30));
      expect(
        notifications.scheduledAt[NotificationIds.uploadAlert],
        DateTime(2026, 12, 17, 11, 30),
      );

      // Waiting since yesterday: the alert is never set in the past.
      await cubit.onSyncFinished(1, waitingSince: DateTime(2026, 12, 16, 9));
      expect(
        notifications.scheduledAt[NotificationIds.uploadAlert],
        DateTime(2026, 12, 17, 12),
      );
      await cubit.close();
    });

    blocTest<SettingsCubit, SettingsState>(
      'changing the language translates scheduled reminders too',
      setUp: () => repository.saved = const AppSettings(
        reminders: ReminderSettings(dailyEnabled: true, weekdays: [1]),
      ),
      build: build,
      act: (cubit) => cubit.setLanguage(AppLanguage.hindi),
      verify: (cubit) {
        expect(cubit.state.settings.language, AppLanguage.hindi);
        expect(notifications.scheduled[NotificationIds.dailyBase + 1], 'विज़िट दर्ज करने का समय');
      },
    );
  });

  test('notification permission is asked on first launch only', () async {
    final cubit = build();

    await cubit.askForNotificationsOnFirstLaunch();
    await cubit.askForNotificationsOnFirstLaunch();

    expect(notifications.prompts, 1);
    expect(repository.saved.askedForNotifications, isTrue);
    await cubit.close();
  });

  test('reminders open the form, upload alerts open the list', () {
    expect(NotificationTarget.forId(NotificationIds.dailyBase + 1), NotificationTarget.logVisit);
    expect(NotificationTarget.forId(NotificationIds.tomorrow), NotificationTarget.logVisit);
    expect(NotificationTarget.forId(NotificationIds.uploadAlert), NotificationTarget.visits);
  });

  test('nextWeekday finds the next matching day and time', () {
    // Thursday 10:00 → next Monday 09:00
    expect(
      LocalNotificationService.nextWeekday(1, 9, 0, from: now),
      DateTime(2026, 12, 21, 9),
    );
    // Thursday 10:00 → same Thursday later at 18:00
    expect(
      LocalNotificationService.nextWeekday(4, 18, 0, from: now),
      DateTime(2026, 12, 17, 18),
    );
    // Thursday 10:00 → Thursday 09:00 has passed, so next week
    expect(
      LocalNotificationService.nextWeekday(4, 9, 0, from: now),
      DateTime(2026, 12, 24, 9),
    );
  });
}
