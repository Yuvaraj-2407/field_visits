import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/config/flavor_config.dart';
import 'core/di/injection.dart';
import 'core/l10n/app_localizations.dart';
import 'core/routing/app_router.dart';
import 'core/sync/sync_scheduler.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_scroll_behavior.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/settings/presentation/widgets/settings_ui_extensions.dart';

class FieldVisitsApp extends StatefulWidget {
  const FieldVisitsApp({super.key});

  @override
  State<FieldVisitsApp> createState() => _FieldVisitsAppState();
}

class _FieldVisitsAppState extends State<FieldVisitsApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ask for notification permission once, after the app is on screen.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => sl<SettingsCubit>().askForNotificationsOnFirstLaunch(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app is a good moment to retry.
    if (state == AppLifecycleState.resumed) {
      sl<SyncScheduler>().runNow();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = sl<FlavorConfig>();
    return BlocProvider.value(
      value: sl<SettingsCubit>(),
      // Rebuild only for things that change the whole app's look or language.
      child: BlocBuilder<SettingsCubit, SettingsState>(
        buildWhen: (p, c) =>
            p.settings.theme != c.settings.theme ||
            p.settings.accent != c.settings.accent ||
            p.settings.language != c.settings.language,
        builder: (context, state) {
          final settings = state.settings;
          final seed = settings.accent.color;
          return MaterialApp(
            onGenerateTitle: (context) => context.l10n.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(seed),
            darkTheme: AppTheme.dark(seed),
            themeMode: settings.theme.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 300),
            locale: settings.language.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            scrollBehavior: const AppScrollBehavior(),
            initialRoute: AppRoutes.splash,
            onGenerateRoute: AppRouter.onGenerateRoute,
            builder: (context, child) {
              // Respect the user's font size, within a range the layout handles.
              final app = MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.4,
                child: child!,
              );
              return config.isDev
                  ? Banner(
                      message: 'DEV',
                      location: BannerLocation.bottomStart,
                      color: AppColors.warning,
                      child: app,
                    )
                  : app;
            },
          );
        },
      ),
    );
  }
}
