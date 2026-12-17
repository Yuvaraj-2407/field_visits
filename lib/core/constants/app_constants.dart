abstract final class AppConstants {
  static const visitsBoxName = 'visits_box';
  static const settingsBoxName = 'settings_box';

  /// Retry backoff: 2s, 4s, 8s … capped at 60s.
  static const retryBaseDelay = Duration(seconds: 2);
  static const retryMaxDelay = Duration(seconds: 60);

  static const shopNameMaxLength = 60;
  static const noteMaxLength = 300;

  static const mockUploadSuccessPath = 'assets/mock_api/upload_visit_success.json';
  static const mockUploadFailurePath = 'assets/mock_api/upload_visit_failure.json';
}

abstract final class AppDurations {
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 520);
  static const staggerStep = Duration(milliseconds: 60);
}
