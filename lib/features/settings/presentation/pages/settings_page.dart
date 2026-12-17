import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/flavor_config.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../domain/entities/app_settings.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/settings_pickers.dart';
import '../widgets/settings_section.dart';

/// Appearance, language, reminders & notifications, and app info.
/// Every change applies instantly and is saved on the device.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MultiBlocListener(
      listeners: [
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (p, c) =>
              c.permissionDenied && p.permissionCheckedAt != c.permissionCheckedAt,
          listener: (context, state) => context.showAppSnackBar(
            l10n.notificationsDenied,
            icon: Icons.notifications_off_outlined,
            actionLabel: state.permissionPermanentlyDenied &&
                    LocalNotificationService.canOpenSystemSettings
                ? l10n.openSettings
                : null,
            onAction: context.read<SettingsCubit>().openSystemSettings,
          ),
        ),
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (p, c) => p.testSentAt != c.testSentAt,
          listener: (context, _) => context.showAppSnackBar(
            l10n.testNotificationSent,
            icon: Icons.notifications_active_outlined,
          ),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings)),
        body: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 640,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: const [
                FadeSlideIn(child: _BrandHeader()),
                AppSpacing.gapLg,
                FadeSlideIn(index: 0, child: _AppearanceSection()),
                AppSpacing.gapLg,
                FadeSlideIn(index: 1, child: _LanguageSection()),
                AppSpacing.gapLg,
                FadeSlideIn(index: 2, child: _RemindersSection()),
                AppSpacing.gapLg,
                FadeSlideIn(index: 3, child: _AboutSection()),
                AppSpacing.gapLg,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final version = context.select((SettingsCubit c) => c.state.appVersion);
    return Row(
      children: [
        AppLogo(size: context.scaled(56)),
        AppSpacing.gapMd,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.appName, style: context.textStyles.titleLarge),
              const SizedBox(height: 2),
              Text(
                version.isEmpty ? l10n.splashTagline : '${l10n.version} $version',
                style: context.textStyles.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    final settings = context.select((SettingsCubit c) => c.state.settings);

    return SettingsSection(
      title: l10n.appearance,
      icon: Icons.palette_outlined,
      children: [
        SettingsTile(
          title: l10n.theme,
          leading: Icons.contrast_rounded,
          below: ThemeModeSelector(selected: settings.theme, onSelected: cubit.setTheme),
        ),
        SettingsTile(
          title: l10n.accentColor,
          leading: Icons.color_lens_outlined,
          below: AccentColorPicker(selected: settings.accent, onSelected: cubit.setAccent),
        ),
      ],
    );
  }
}

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    final current = context.select((SettingsCubit c) => c.state.settings.language);

    return SettingsSection(
      title: context.l10n.language,
      icon: Icons.translate_rounded,
      children: [
        for (final language in AppLanguage.values)
          SettingsTile(
            title: language.nativeName,
            onTap: () => cubit.setLanguage(language),
            trailing: AnimatedOpacity(
              opacity: language == current ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: Icon(Icons.check_circle_rounded, color: context.colors.primary),
            ),
          ),
      ],
    );
  }
}

class _RemindersSection extends StatelessWidget {
  const _RemindersSection();

  Future<void> _pickTime(BuildContext context, ReminderSettings r) async {
    final cubit = context.read<SettingsCubit>();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: r.hour, minute: r.minute),
    );
    if (picked != null) await cubit.setReminderTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    final state = context.watch<SettingsCubit>().state;
    final r = state.settings.reminders;
    final canSchedule = state.canScheduleNotifications;
    final material = MaterialLocalizations.of(context);
    final time = material.formatTimeOfDay(TimeOfDay(hour: r.hour, minute: r.minute));
    final tomorrowAt = r.tomorrowReminderAt;

    return SettingsSection(
      title: l10n.reminders,
      icon: Icons.notifications_none_rounded,
      children: [
        if (!canSchedule)
          SettingsTile(
            title: l10n.schedulingUnsupported,
            leading: Icons.info_outline_rounded,
          ),
        SettingsTile(
          title: l10n.dailyReminder,
          subtitle: l10n.dailyReminderSubtitle,
          leading: Icons.alarm_rounded,
          enabled: canSchedule,
          onTap: () => cubit.setDailyReminder(!r.dailyEnabled),
          trailing: Switch(
            value: r.dailyEnabled && canSchedule,
            onChanged: canSchedule ? cubit.setDailyReminder : null,
          ),
        ),
        SettingsTile(
          title: l10n.reminderTime,
          leading: Icons.schedule_rounded,
          enabled: canSchedule,
          onTap: () => _pickTime(context, r),
          trailing: Text(
            time,
            style: context.textStyles.titleMedium?.copyWith(color: context.colors.primary),
          ),
        ),
        SettingsTile(
          title: l10n.reminderDays,
          leading: Icons.date_range_rounded,
          enabled: canSchedule && r.dailyEnabled,
          below: WeekdayPicker(
            selected: r.weekdays,
            enabled: canSchedule && r.dailyEnabled,
            onToggle: cubit.toggleWeekday,
          ),
        ),
        SettingsTile(
          title: l10n.remindTomorrow,
          subtitle: tomorrowAt == null
              ? l10n.remindTomorrowSubtitle
              : l10n.reminderSetFor(
                  '${material.formatMediumDate(tomorrowAt)}, '
                  '${material.formatTimeOfDay(TimeOfDay.fromDateTime(tomorrowAt))}',
                ),
          leading: Icons.event_available_rounded,
          enabled: canSchedule,
          trailing: tomorrowAt == null
              ? FilledButton.tonal(
                  onPressed: canSchedule ? cubit.scheduleTomorrowReminder : null,
                  child: Text(l10n.setReminder),
                )
              : TextButton(
                  onPressed: cubit.cancelTomorrowReminder,
                  child: Text(l10n.cancel),
                ),
        ),
        SettingsTile(
          title: l10n.uploadAlerts,
          subtitle: l10n.uploadAlertsSubtitle,
          leading: Icons.cloud_upload_outlined,
          enabled: canSchedule,
          onTap: () => cubit.setUploadAlerts(!r.uploadAlertsEnabled),
          trailing: Switch(
            value: r.uploadAlertsEnabled && canSchedule,
            onChanged: canSchedule ? cubit.setUploadAlerts : null,
          ),
        ),
        if (state.canShowNotifications)
          SettingsTile(
            title: l10n.testNotification,
            leading: Icons.notifications_active_outlined,
            onTap: cubit.sendTestNotification,
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
      ],
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final version = context.select((SettingsCubit c) => c.state.appVersion);
    final config = sl<FlavorConfig>();

    return SettingsSection(
      title: l10n.about,
      icon: Icons.info_outline_rounded,
      children: [
        SettingsTile(
          title: l10n.version,
          leading: Icons.verified_outlined,
          trailing: Text(version.isEmpty ? '—' : version),
        ),
        // Developer info: customers on the prod build never see it.
        if (config.isDev)
          SettingsTile(
            title: l10n.environment,
            leading: Icons.dns_outlined,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                config.flavor.name.toUpperCase(),
                style: context.textStyles.labelMedium?.copyWith(color: AppColors.warning),
              ),
            ),
          ),
        SettingsTile(
          title: l10n.dataStorage,
          subtitle: l10n.dataStorageSubtitle,
          leading: Icons.lock_outline_rounded,
        ),
      ],
    );
  }
}
