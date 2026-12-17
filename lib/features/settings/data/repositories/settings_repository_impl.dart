import 'package:hive/hive.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../models/app_settings_model.dart';

class HiveSettingsRepository implements SettingsRepository {
  HiveSettingsRepository(this._box);

  static const _key = 'app_settings';
  final Box<dynamic> _box;

  @override
  AppSettings get current {
    final raw = _box.get(_key);
    if (raw is! Map<dynamic, dynamic>) return const AppSettings();
    try {
      return AppSettingsModel.fromJson(raw);
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) =>
      _box.put(_key, AppSettingsModel.toJson(settings));
}
