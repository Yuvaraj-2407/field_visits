import '../../domain/entities/app_settings.dart';

/// Map <-> AppSettings for Hive. Unknown or broken values fall back to
/// defaults, so an old or corrupted record never stops the app starting.
abstract final class AppSettingsModel {
  static Map<String, dynamic> toJson(AppSettings s) => {
        'theme': s.theme.name,
        'language': s.language.name,
        'accent': s.accent.name,
        'askedForNotifications': s.askedForNotifications,
        'dailyEnabled': s.reminders.dailyEnabled,
        'hour': s.reminders.hour,
        'minute': s.reminders.minute,
        'weekdays': s.reminders.weekdays,
        'uploadAlertsEnabled': s.reminders.uploadAlertsEnabled,
        'tomorrowReminderAt': s.reminders.tomorrowReminderAt?.toIso8601String(),
      };

  static AppSettings fromJson(Map<dynamic, dynamic> json) {
    const defaults = AppSettings();
    const r = ReminderSettings();
    final weekdays = (json['weekdays'] as List<dynamic>?)
            ?.whereType<int>()
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        r.weekdays;
    final tomorrow = json['tomorrowReminderAt'] as String?;

    return AppSettings(
      theme: _byName(ThemePreference.values, json['theme'], defaults.theme),
      language: _byName(AppLanguage.values, json['language'], defaults.language),
      accent: _byName(AccentColor.values, json['accent'], defaults.accent),
      askedForNotifications: json['askedForNotifications'] as bool? ?? false,
      reminders: ReminderSettings(
        dailyEnabled: json['dailyEnabled'] as bool? ?? r.dailyEnabled,
        hour: json['hour'] as int? ?? r.hour,
        minute: json['minute'] as int? ?? r.minute,
        weekdays: weekdays.isEmpty ? r.weekdays : (weekdays..sort()),
        uploadAlertsEnabled: json['uploadAlertsEnabled'] as bool? ?? r.uploadAlertsEnabled,
        tomorrowReminderAt: tomorrow == null ? null : DateTime.tryParse(tomorrow),
      ),
    );
  }

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
