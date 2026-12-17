import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'translations.dart';

/// App strings in English, Tamil, Hindi and Arabic (RTL).
///
/// Hand-written instead of `gen-l10n` so the project needs no code generation:
/// add a key to `translations.dart`, add a getter here.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('en'),
    Locale('ta'),
    Locale('hi'),
    Locale('ar'),
  ];

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    _AppLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ??
      AppLocalizations(const Locale('en'));

  /// For code without a BuildContext, e.g. notification text.
  static AppLocalizations forLanguageCode(String code) =>
      AppLocalizations(Locale(code));

  String _t(String key) =>
      kTranslations[locale.languageCode]?[key] ?? kTranslations['en']![key] ?? key;

  String get appName => _t('appName');
  String get todaysVisits => _t('todaysVisits');
  String get yesterday => _t('yesterday');
  String get logVisit => _t('logVisit');
  String get syncNow => _t('syncNow');
  String get settings => _t('settings');
  String get noVisitsTitle => _t('noVisitsTitle');
  String get noVisitsMessage => _t('noVisitsMessage');
  String get noVisitsMessageWide => _t('noVisitsMessageWide');
  String get offlineBanner => _t('offlineBanner');
  String get loadFailedTitle => _t('loadFailedTitle');
  String get loadFailedMessage => _t('loadFailedMessage');
  String get visitDeleted => _t('visitDeleted');
  String get undo => _t('undo');
  String get visitSaved => _t('visitSaved');
  String get visitUpdated => _t('visitUpdated');
  String get genericError => _t('genericError');
  String get statusWaiting => _t('statusWaiting');
  String get statusUploading => _t('statusUploading');
  String get statusUploaded => _t('statusUploaded');
  String get summaryVisits => _t('summaryVisits');
  String get summaryUploaded => _t('summaryUploaded');
  String get summaryWaiting => _t('summaryWaiting');
  String get allUploaded => _t('allUploaded');
  String waitingToUpload(int n) => _t('waitingToUpload').replaceAll('{n}', '$n');
  String get newVisit => _t('newVisit');
  String get editVisit => _t('editVisit');
  String get shopName => _t('shopName');
  String get shopNameHint => _t('shopNameHint');
  String get outcome => _t('outcome');
  String get note => _t('note');
  String get noteHint => _t('noteHint');
  String get saveVisit => _t('saveVisit');
  String get saveChanges => _t('saveChanges');
  String get worksOfflineHint => _t('worksOfflineHint');
  String get shopNameRequired => _t('shopNameRequired');
  String get outcomeRequired => _t('outcomeRequired');
  String get cancel => _t('cancel');
  String get edit => _t('edit');
  String get delete => _t('delete');
  String get moreActions => _t('moreActions');
  String get outcomeOrderPlaced => _t('outcomeOrderPlaced');
  String get outcomeFollowUp => _t('outcomeFollowUp');
  String get outcomeNotInterested => _t('outcomeNotInterested');
  String get outcomeShopClosed => _t('outcomeShopClosed');
  String get appearance => _t('appearance');
  String get theme => _t('theme');
  String get themeSystem => _t('themeSystem');
  String get themeLight => _t('themeLight');
  String get themeDark => _t('themeDark');
  String get accentColor => _t('accentColor');
  String get language => _t('language');
  String get reminders => _t('reminders');
  String get dailyReminder => _t('dailyReminder');
  String get dailyReminderSubtitle => _t('dailyReminderSubtitle');
  String get reminderTime => _t('reminderTime');
  String get reminderDays => _t('reminderDays');
  String get remindTomorrow => _t('remindTomorrow');
  String get remindTomorrowSubtitle => _t('remindTomorrowSubtitle');
  String reminderSetFor(String when) => _t('reminderSetFor').replaceAll('{when}', when);
  String get setReminder => _t('setReminder');
  String get uploadAlerts => _t('uploadAlerts');
  String get uploadAlertsSubtitle => _t('uploadAlertsSubtitle');
  String get testNotification => _t('testNotification');
  String get testNotificationSent => _t('testNotificationSent');
  String get schedulingUnsupported => _t('schedulingUnsupported');
  String get notificationsDenied => _t('notificationsDenied');
  String get openSettings => _t('openSettings');
  String get shopPhoto => _t('shopPhoto');
  String get photoOptional => _t('photoOptional');
  String get addShopPhoto => _t('addShopPhoto');
  String get camera => _t('camera');
  String get gallery => _t('gallery');
  String get removePhoto => _t('removePhoto');
  String get photoAccessDenied => _t('photoAccessDenied');
  String get photoFailed => _t('photoFailed');
  String get viewPhoto => _t('viewPhoto');
  String get splashTagline => _t('splashTagline');
  String get featureOffline => _t('featureOffline');
  String get featureAutoSync => _t('featureAutoSync');
  String get featurePhotos => _t('featurePhotos');
  String get featureReminders => _t('featureReminders');
  String get goodMorning => _t('goodMorning');
  String get goodAfternoon => _t('goodAfternoon');
  String get goodEvening => _t('goodEvening');
  String get about => _t('about');
  String get version => _t('version');
  String get environment => _t('environment');
  String get dataStorage => _t('dataStorage');
  String get dataStorageSubtitle => _t('dataStorageSubtitle');
  String get notifDailyTitle => _t('notifDailyTitle');
  String get notifDailyBody => _t('notifDailyBody');
  String get notifTomorrowTitle => _t('notifTomorrowTitle');
  String get notifTomorrowBody => _t('notifTomorrowBody');
  String get notifUploadTitle => _t('notifUploadTitle');
  String notifUploadBody(int n) =>
      _t(n == 1 ? 'notifUploadBodyOne' : 'notifUploadBody').replaceAll('{n}', '$n');
  String get notifTestTitle => _t('notifTestTitle');
  String get notifTestBody => _t('notifTestBody');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales
      .any((l) => l.languageCode == locale.languageCode);

  @override
  // Synchronous, so there is no blank frame on launch or when the language changes.
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
