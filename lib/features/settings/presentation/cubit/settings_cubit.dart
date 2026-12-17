import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

part 'settings_state.dart';

/// App-wide settings: theme, language, accent colour and reminders.
/// Provided above MaterialApp, so a change re-themes / re-translates instantly.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required SettingsRepository repository,
    required NotificationService notifications,
    required Future<String> Function() loadAppVersion,
    DateTime Function()? clock,
  })  : _repository = repository,
        _notifications = notifications,
        _loadAppVersion = loadAppVersion,
        _clock = clock ?? DateTime.now,
        super(
          SettingsState(
            settings: repository.current,
            canShowNotifications: notifications.canShow,
            canScheduleNotifications: notifications.canSchedule,
          ),
        ) {
    _dropExpiredTomorrowReminder();
  }

  final SettingsRepository _repository;
  final NotificationService _notifications;
  final Future<String> Function() _loadAppVersion;
  final DateTime Function() _clock;

  AppSettings get _s => state.settings;
  ReminderSettings get _r => state.settings.reminders;
  AppLocalizations get _strings => AppLocalizations.forLanguageCode(_s.language.code);

  Future<void> loadAppVersion() async {
    try {
      final version = await _loadAppVersion(); // then read the latest state
      emit(state.copyWith(appVersion: version));
    } catch (_) {/* version is informational only */}
  }

  // ── Appearance ───────────────────────────────────────────────

  Future<void> setTheme(ThemePreference theme) => _save(_s.copyWith(theme: theme));

  Future<void> setAccent(AccentColor accent) => _save(_s.copyWith(accent: accent));

  Future<void> setLanguage(AppLanguage language) async {
    await _save(_s.copyWith(language: language));
    // Scheduled notification text should follow the new language too.
    await _rescheduleDaily();
    final at = _r.tomorrowReminderAt;
    if (at != null) await _scheduleTomorrowAt(at);
  }

  // ── Reminders ────────────────────────────────────────────────

  Future<void> setDailyReminder(bool enabled) async {
    if (enabled && !await _ensurePermission()) return;
    await _save(_s.copyWith(reminders: _r.copyWith(dailyEnabled: enabled)));
    await _rescheduleDaily();
  }

  Future<void> setReminderTime(int hour, int minute) async {
    await _save(_s.copyWith(reminders: _r.copyWith(hour: hour, minute: minute)));
    await _rescheduleDaily();
  }

  /// Turns a weekday on/off. At least one day always stays selected.
  Future<void> toggleWeekday(int weekday) async {
    final days = {..._r.weekdays};
    if (days.contains(weekday)) {
      if (days.length == 1) return;
      days.remove(weekday);
    } else {
      days.add(weekday);
    }
    await _save(_s.copyWith(reminders: _r.copyWith(weekdays: days.toList()..sort())));
    await _rescheduleDaily();
  }

  /// One reminder tomorrow at the chosen reminder time.
  Future<void> scheduleTomorrowReminder() async {
    if (!await _ensurePermission()) return;
    final now = _clock();
    final at = DateTime(now.year, now.month, now.day + 1, _r.hour, _r.minute);
    await _scheduleTomorrowAt(at);
    await _save(_s.copyWith(reminders: _r.copyWith(tomorrowReminderAt: () => at)));
  }

  Future<void> cancelTomorrowReminder() async {
    await _notifications.cancel(NotificationIds.tomorrow);
    await _save(_s.copyWith(reminders: _r.copyWith(tomorrowReminderAt: () => null)));
  }

  Future<void> setUploadAlerts(bool enabled) async {
    if (enabled && !await _ensurePermission()) return;
    await _save(_s.copyWith(reminders: _r.copyWith(uploadAlertsEnabled: enabled)));
    if (!enabled) await _notifications.cancel(NotificationIds.uploadAlert);
  }

  Future<void> sendTestNotification() async {
    if (!await _ensurePermission()) return;
    await _notifications.showNow(
      id: NotificationIds.test,
      title: _strings.notifTestTitle,
      body: _strings.notifTestBody,
    );
    emit(state.copyWith(testSentAt: _clock()));
  }

  /// Called after every sync. If visits are still waiting, the user hears about
  /// it 2 hours after the oldest one was saved (unless a sync uploads them
  /// first). Counting from the visit means retries don't push the alert back.
  Future<void> onSyncFinished(int remaining, {DateTime? waitingSince}) async {
    if (!_r.uploadAlertsEnabled || !state.canScheduleNotifications) return;
    if (remaining <= 0) {
      await _notifications.cancel(NotificationIds.uploadAlert);
      return;
    }
    const delay = Duration(hours: 2);
    final now = _clock();
    var at = (waitingSince ?? now).add(delay);
    if (!at.isAfter(now)) at = now.add(delay); // already told: remind later
    await _notifications.scheduleOnce(
      id: NotificationIds.uploadAlert,
      at: at,
      title: _strings.notifUploadTitle,
      body: _strings.notifUploadBody(remaining),
    );
  }

  /// First launch only: ask for notification permission once, so reminders
  /// can work later. Never asks again (the user can enable it in Settings).
  Future<void> askForNotificationsOnFirstLaunch() async {
    if (_s.askedForNotifications || !state.canShowNotifications) return;
    await _save(_s.copyWith(askedForNotifications: true));
    await _notifications.requestPermission();
  }

  /// Sends the user to system settings after a permanent "no".
  Future<void> openSystemSettings() => _notifications.openSystemSettings();

  // ── Internals ────────────────────────────────────────────────

  Future<bool> _ensurePermission() async {
    final status = await _notifications.requestPermission();
    final granted = status == NotificationPermissionStatus.granted;
    emit(
      state.copyWith(
        permissionDenied: !granted,
        permissionPermanentlyDenied:
            status == NotificationPermissionStatus.permanentlyDenied,
        // New timestamp so the "turned off" message shows again on each attempt.
        permissionCheckedAt: _clock(),
      ),
    );
    return granted;
  }

  Future<void> _rescheduleDaily() async {
    for (var day = 1; day <= 7; day++) {
      await _notifications.cancel(NotificationIds.dailyBase + day);
    }
    if (!_r.dailyEnabled) return;
    for (final day in _r.weekdays) {
      await _notifications.scheduleWeekly(
        id: NotificationIds.dailyBase + day,
        weekday: day,
        hour: _r.hour,
        minute: _r.minute,
        title: _strings.notifDailyTitle,
        body: _strings.notifDailyBody,
      );
    }
  }

  Future<void> _scheduleTomorrowAt(DateTime at) => _notifications.scheduleOnce(
        id: NotificationIds.tomorrow,
        at: at,
        title: _strings.notifTomorrowTitle,
        body: _strings.notifTomorrowBody,
      );

  void _dropExpiredTomorrowReminder() {
    final at = _r.tomorrowReminderAt;
    if (at != null && at.isBefore(_clock())) {
      _save(_s.copyWith(reminders: _r.copyWith(tomorrowReminderAt: () => null)));
    }
  }

  Future<void> _save(AppSettings settings) async {
    emit(state.copyWith(settings: settings));
    await _repository.save(settings);
  }
}
