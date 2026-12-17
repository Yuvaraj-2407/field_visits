import '../entities/app_settings.dart';

abstract interface class SettingsRepository {
  /// Settings are tiny and needed on the first frame, so they're read synchronously.
  AppSettings get current;

  Future<void> save(AppSettings settings);
}
