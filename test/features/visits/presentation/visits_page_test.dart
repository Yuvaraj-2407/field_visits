import 'package:field_visits/core/di/injection.dart';
import 'package:field_visits/core/l10n/app_localizations.dart';
import 'package:field_visits/core/notifications/notification_service.dart';
import 'package:field_visits/core/routing/app_router.dart';
import 'package:field_visits/core/sync/sync_scheduler.dart';
import 'package:field_visits/core/theme/app_theme.dart';
import 'package:field_visits/features/visits/data/repositories/visit_repository_impl.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';
import 'package:field_visits/features/visits/domain/usecases/visit_usecases.dart';
import 'package:field_visits/features/visits/presentation/bloc/visits_bloc.dart';
import 'package:field_visits/features/visits/presentation/pages/visits_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

/// Draws the real home screen on top of in-memory storage.
void main() {
  late InMemoryVisitLocalDataSource local;
  late LocalNotificationService notifications;
  final openedRoutes = <String?>[];

  setUp(() {
    openedRoutes.clear();
    local = InMemoryVisitLocalDataSource();
    final repository = VisitRepositoryImpl(
      local: local,
      remote: ScriptedRemoteDataSource(),
      photos: InMemoryPhotoDataSource(),
    );
    final connectivity = FakeConnectivityService();
    notifications = LocalNotificationService();
    sl
      ..registerSingleton<NotificationService>(notifications)
      ..registerSingleton(GetVisitPhoto(repository))
      ..registerFactory(
        () => VisitsBloc(
          watchVisitHistory: WatchVisitHistory(repository, clock: DateTime.now),
          deleteVisit: DeleteVisit(repository),
          restoreVisit: RestoreVisit(repository),
          syncScheduler: SyncScheduler(
            task: () async => (await repository.syncPendingVisits()).remaining,
            connectivity: connectivity,
            autoRetry: false,
          ),
          connectivity: connectivity,
        ),
      );
  });

  tearDown(sl.reset);

  Future<void> openPage(WidgetTester tester, {Size size = const Size(360, 800)}) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const VisitsPage(),
        onGenerateRoute: (settings) {
          openedRoutes.add(settings.name);
          return MaterialPageRoute<bool>(builder: (_) => const Scaffold());
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  final now = DateTime.now();
  final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
  final older = DateTime(now.year, now.month, now.day - 9, 12);

  testWidgets('past visits show under a heading per day', (tester) async {
    await local.upsert(buildVisit(id: 't', shopName: 'Today Shop', createdAt: now));
    await local.upsert(buildVisit(id: 'y', shopName: 'Old Shop', createdAt: yesterday));
    await local.upsert(buildVisit(id: 'o', shopName: 'Older Shop', createdAt: older));

    await openPage(tester);

    expect(find.text('Today Shop'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Old Shop'), findsOneWidget);
    expect(find.text('Older Shop'), findsOneWidget);
  });

  testWidgets("yesterday's visits show even when today has none", (tester) async {
    await local.upsert(
      buildVisit(shopName: 'Old Shop', createdAt: yesterday, syncStatus: SyncStatus.synced),
    );

    await openPage(tester);

    expect(find.text('No visits yet today'), findsOneWidget);
    expect(find.text('Old Shop'), findsOneWidget);
  });

  // An overflow throws, so drawing the page is the check.
  for (final size in const [Size(320, 568), Size(430, 932), Size(800, 1280)]) {
    testWidgets('fits a ${size.width.toInt()}x${size.height.toInt()} screen', (tester) async {
      await local.upsert(
        buildVisit(shopName: 'Sri Lakshmi Narayana Provision Stores', createdAt: now),
      );

      await openPage(tester, size: size);

      expect(find.text('Sri Lakshmi Narayana Provision Stores'), findsOneWidget);
    });
  }

  testWidgets('tapping a reminder opens the form', (tester) async {
    await openPage(tester);

    notifications.tapped.value = NotificationTarget.logVisit;
    await tester.pumpAndSettle();

    expect(openedRoutes, [AppRoutes.visitForm]);
    expect(notifications.tapped.value, isNull);
  });
}
