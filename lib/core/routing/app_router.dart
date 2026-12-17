import 'package:flutter/material.dart';

import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/visits/domain/entities/visit.dart';
import '../../features/visits/presentation/pages/visit_form_page.dart';
import '../../features/visits/presentation/pages/visits_page.dart';
import '../constants/app_constants.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const visits = '/visits';
  static const visitForm = '/visit-form';
  static const settings = '/settings';
}

abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.visitForm:
        final visit = settings.arguments as Visit?;
        return AppPageRoute<bool>(
          settings: settings,
          builder: (_) => VisitFormPage(initialVisit: visit),
        );
      case AppRoutes.settings:
        return AppPageRoute<void>(
          settings: settings,
          builder: (_) => const SettingsPage(),
        );
      case AppRoutes.visits:
        return AppPageRoute<void>(
          settings: settings,
          builder: (_) => const VisitsPage(),
        );
      case AppRoutes.splash:
      default:
        return AppPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashPage(),
        );
    }
  }
}

/// Fade + slight upward slide, used for every screen.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required WidgetBuilder builder, super.settings})
      : super(
          transitionDuration: AppDurations.medium,
          reverseTransitionDuration: AppDurations.fast,
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
