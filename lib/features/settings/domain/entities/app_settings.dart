import 'package:equatable/equatable.dart';

enum ThemePreference { system, light, dark }

enum AppLanguage {
  english('en', 'English'),
  tamil('ta', 'தமிழ்'),
  hindi('hi', 'हिन्दी'),
  arabic('ar', 'العربية');

  const AppLanguage(this.code, this.nativeName);

  final String code;

  /// Shown in its own script, so people can always find their language.
  final String nativeName;
}

enum AccentColor { indigo, teal, orange, rose, emerald }

/// How and when the user wants to be reminded.
class ReminderSettings extends Equatable {
  const ReminderSettings({
    this.dailyEnabled = false,
    this.hour = 9,
    this.minute = 0,
    this.weekdays = const [1, 2, 3, 4, 5, 6],
    this.uploadAlertsEnabled = false,
    this.tomorrowReminderAt,
  });

  final bool dailyEnabled;
  final int hour;
  final int minute;

  /// 1 = Monday … 7 = Sunday, sorted.
  final List<int> weekdays;
  final bool uploadAlertsEnabled;

  /// Set while a one-off "remind me tomorrow" is pending.
  final DateTime? tomorrowReminderAt;

  ReminderSettings copyWith({
    bool? dailyEnabled,
    int? hour,
    int? minute,
    List<int>? weekdays,
    bool? uploadAlertsEnabled,
    DateTime? Function()? tomorrowReminderAt,
  }) {
    return ReminderSettings(
      dailyEnabled: dailyEnabled ?? this.dailyEnabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      weekdays: weekdays ?? this.weekdays,
      uploadAlertsEnabled: uploadAlertsEnabled ?? this.uploadAlertsEnabled,
      tomorrowReminderAt:
          tomorrowReminderAt != null ? tomorrowReminderAt() : this.tomorrowReminderAt,
    );
  }

  @override
  List<Object?> get props =>
      [dailyEnabled, hour, minute, weekdays, uploadAlertsEnabled, tomorrowReminderAt];
}

class AppSettings extends Equatable {
  const AppSettings({
    this.theme = ThemePreference.system,
    this.language = AppLanguage.english,
    this.accent = AccentColor.indigo,
    this.reminders = const ReminderSettings(),
    this.askedForNotifications = false,
  });

  final ThemePreference theme;
  final AppLanguage language;
  final AccentColor accent;
  final ReminderSettings reminders;

  /// The notification prompt is shown once, on first launch.
  final bool askedForNotifications;

  AppSettings copyWith({
    ThemePreference? theme,
    AppLanguage? language,
    AccentColor? accent,
    ReminderSettings? reminders,
    bool? askedForNotifications,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      language: language ?? this.language,
      accent: accent ?? this.accent,
      reminders: reminders ?? this.reminders,
      askedForNotifications: askedForNotifications ?? this.askedForNotifications,
    );
  }

  @override
  List<Object?> get props => [theme, language, accent, reminders, askedForNotifications];
}
