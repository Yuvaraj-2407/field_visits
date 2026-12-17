part of 'settings_cubit.dart';

final class SettingsState extends Equatable {
  const SettingsState({
    required this.settings,
    required this.canShowNotifications,
    required this.canScheduleNotifications,
    this.appVersion = '',
    this.permissionDenied = false,
    this.permissionPermanentlyDenied = false,
    this.permissionCheckedAt,
    this.testSentAt,
  });

  final AppSettings settings;
  final bool canShowNotifications;

  /// False on web: browsers can't schedule notifications for later.
  final bool canScheduleNotifications;
  final String appVersion;

  /// True after the user declined the OS notification prompt.
  final bool permissionDenied;

  /// The OS won't show the prompt again: only system settings can fix it.
  final bool permissionPermanentlyDenied;
  final DateTime? permissionCheckedAt;

  /// Changes each time a test notification is sent (drives the snackbar).
  final DateTime? testSentAt;

  SettingsState copyWith({
    AppSettings? settings,
    String? appVersion,
    bool? permissionDenied,
    bool? permissionPermanentlyDenied,
    DateTime? permissionCheckedAt,
    DateTime? testSentAt,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      canShowNotifications: canShowNotifications,
      canScheduleNotifications: canScheduleNotifications,
      appVersion: appVersion ?? this.appVersion,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      permissionPermanentlyDenied:
          permissionPermanentlyDenied ?? this.permissionPermanentlyDenied,
      permissionCheckedAt: permissionCheckedAt ?? this.permissionCheckedAt,
      testSentAt: testSentAt ?? this.testSentAt,
    );
  }

  @override
  List<Object?> get props => [
        settings,
        canShowNotifications,
        canScheduleNotifications,
        appVersion,
        permissionDenied,
        permissionPermanentlyDenied,
        permissionCheckedAt,
        testSentAt,
      ];
}
