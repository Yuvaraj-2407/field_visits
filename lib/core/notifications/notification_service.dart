import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../theme/app_colors.dart';

/// Fixed ids so each kind of notification can be replaced or cancelled.
abstract final class NotificationIds {
  static const test = 1;

  /// Weekly reminders use dailyBase + weekday (1 = Monday … 7 = Sunday).
  static const dailyBase = 100;
  static const tomorrow = 200;
  static const uploadAlert = 300;
}

/// Where tapping a notification takes the user.
enum NotificationTarget {
  /// Reminders: straight to the "Log a visit" form.
  logVisit,

  /// Upload alerts: the list, where the waiting visits are.
  visits;

  static NotificationTarget forId(int? id) =>
      id == NotificationIds.uploadAlert ? visits : logVisit;
}

enum NotificationPermissionStatus {
  granted,
  denied,

  /// The user said "don't ask again" / turned it off in system settings.
  /// The app can no longer show the prompt; only system settings can fix it.
  permanentlyDenied,
}

/// Local (on-device) notifications. No server, no push credentials.
abstract interface class NotificationService {
  /// Can show a notification right now (all platforms incl. web).
  bool get canShow;

  /// Can schedule notifications for later (not on web).
  bool get canSchedule;

  /// Set when the user taps a notification, also when that tap started the
  /// app. Whoever handles it sets it back to null.
  ValueNotifier<NotificationTarget?> get tapped;

  Future<void> init();

  /// Shows the OS permission prompt if needed and returns the result.
  Future<NotificationPermissionStatus> requestPermission();

  /// Opens this app's page in system settings (to re-enable notifications).
  Future<void> openSystemSettings();

  Future<void> showNow({required int id, required String title, required String body});

  Future<void> scheduleOnce({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  });

  /// Repeats every week on [weekday] (1 = Monday) at [hour]:[minute].
  Future<void> scheduleWeekly({
    required int id,
    required int weekday,
    required int hour,
    required int minute,
    required String title,
    required String body,
  });

  Future<void> cancel(int id);
}

class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  final tapped = ValueNotifier<NotificationTarget?>(null);

  static const _channelId = 'visit_reminders';
  static const _channelName = 'Visit reminders';

  static bool get _isDesktopOrMobile =>
      !kIsWeb &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }.contains(defaultTargetPlatform);

  @override
  bool get canShow => kIsWeb || _isDesktopOrMobile;

  @override
  bool get canSchedule => _isDesktopOrMobile;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Daily reminders and upload alerts',
      importance: Importance.high,
      priority: Priority.high,
      color: AppColors.brand,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
    windows: WindowsNotificationDetails(),
  );

  @override
  Future<void> init() async {
    if (!canShow) return;
    try {
      if (canSchedule) {
        tzdata.initializeTimeZones();
        tz.setLocalLocation(_deviceLocation());
      }
      const darwin = DarwinInitializationSettings(
        // Ask only when the user turns a reminder on, not at app start.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_visit'),
          iOS: darwin,
          macOS: darwin,
          windows: WindowsInitializationSettings(
            appName: 'Field Visits',
            appUserModelId: 'Com.Yuvaraj.FieldVisits',
            guid: '4c6f4b8e-2a1d-4f7b-9a3e-6d2c1b0e5f71',
          ),
          web: WebInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) =>
            tapped.value = NotificationTarget.forId(response.id),
      );
      // The app was closed and a tap on a notification opened it.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        tapped.value = NotificationTarget.forId(launch?.notificationResponse?.id);
      }
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  /// Finds the time zone that matches the device clock right now, so
  /// "9:00 AM" means 9:00 AM local time, with no extra plugin needed.
  static tz.Location _deviceLocation() {
    final now = DateTime.now();
    tz.Location? sameOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      final there = tz.TZDateTime.now(location);
      if (there.timeZoneOffset != now.timeZoneOffset) continue;
      if (there.timeZone.abbreviation == now.timeZoneName) return location;
      sameOffset ??= location;
    }
    return sameOffset ?? tz.UTC;
  }

  /// Android & iOS go through permission_handler, which also reports
  /// "permanently denied" so we can send the user to system settings.
  /// macOS and web use the notification plugin's own prompt.
  static bool get _usePermissionHandler =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    if (!canShow) return NotificationPermissionStatus.denied;
    try {
      if (_usePermissionHandler) {
        var status = await Permission.notification.status;
        if (status.isGranted || status.isProvisional) {
          return NotificationPermissionStatus.granted;
        }
        if (!status.isPermanentlyDenied) {
          status = await Permission.notification.request();
        }
        if (status.isGranted || status.isProvisional) {
          return NotificationPermissionStatus.granted;
        }
        return status.isPermanentlyDenied || status.isRestricted
            ? NotificationPermissionStatus.permanentlyDenied
            : NotificationPermissionStatus.denied;
      }

      final bool? granted;
      if (kIsWeb) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<WebFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.macOS) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      } else {
        granted = true; // Windows: no runtime prompt
      }
      return (granted ?? false)
          ? NotificationPermissionStatus.granted
          : NotificationPermissionStatus.denied;
    } catch (e) {
      debugPrint('Permission request failed: $e');
      return NotificationPermissionStatus.denied;
    }
  }

  @override
  Future<void> openSystemSettings() async {
    if (!_usePermissionHandler) return;
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('Could not open settings: $e');
    }
  }

  /// True where we can open the app's system settings page.
  static bool get canOpenSystemSettings => _usePermissionHandler;

  @override
  Future<void> showNow({required int id, required String title, required String body}) =>
      _guard(() => _plugin.show(
            id: id,
            title: title,
            body: body,
            notificationDetails: _details,
          ));

  @override
  Future<void> scheduleOnce({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    if (!canSchedule) return;
    await _guard(() => _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(at, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        ));
  }

  @override
  Future<void> scheduleWeekly({
    required int id,
    required int weekday,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (!canSchedule) return;
    await _guard(() => _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(nextWeekday(weekday, hour, minute), tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        ));
  }

  @override
  Future<void> cancel(int id) => _guard(() => _plugin.cancel(id: id));

  /// Next moment that falls on [weekday] at [hour]:[minute], after [from].
  @visibleForTesting
  static DateTime nextWeekday(int weekday, int hour, int minute, {DateTime? from}) {
    final now = from ?? DateTime.now();
    var candidate = DateTime(now.year, now.month, now.day, hour, minute);
    while (candidate.weekday != weekday || !candidate.isAfter(now)) {
      candidate = DateTime(candidate.year, candidate.month, candidate.day + 1, hour, minute);
    }
    return candidate;
  }

  /// Notifications are best-effort: a failure must never break the app.
  Future<void> _guard(Future<void> Function() action) async {
    if (!_ready) return;
    try {
      await action();
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }
}
