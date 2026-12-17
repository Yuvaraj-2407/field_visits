import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../domain/entities/app_settings.dart';

extension ThemePreferenceUi on ThemePreference {
  ThemeMode get themeMode => switch (this) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      };

  String label(AppLocalizations l10n) => switch (this) {
        ThemePreference.system => l10n.themeSystem,
        ThemePreference.light => l10n.themeLight,
        ThemePreference.dark => l10n.themeDark,
      };

  IconData get icon => switch (this) {
        ThemePreference.system => Icons.brightness_auto_rounded,
        ThemePreference.light => Icons.light_mode_rounded,
        ThemePreference.dark => Icons.dark_mode_rounded,
      };
}

extension AccentColorUi on AccentColor {
  Color get color => switch (this) {
        AccentColor.indigo => const Color(0xFF4F46E5),
        AccentColor.teal => const Color(0xFF0D9488),
        AccentColor.orange => const Color(0xFFEA580C),
        AccentColor.rose => const Color(0xFFE11D48),
        AccentColor.emerald => const Color(0xFF059669),
      };
}

extension AppLanguageUi on AppLanguage {
  Locale get locale => Locale(code);
}
