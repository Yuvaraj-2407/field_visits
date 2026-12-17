import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/flavor_config.dart';
import 'core/di/injection.dart';
import 'core/sync/sync_scheduler.dart';
import 'core/usecase/usecase.dart';
import 'features/visits/domain/usecases/visit_usecases.dart';

/// Shared start-up for every flavor.
Future<void> bootstrap(FlavorConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Production: forward to Crashlytics here.
  };

  await configureDependencies(config);
  sl<SyncScheduler>().start();
  // Remove photos of visits deleted in an earlier session (after Undo expired).
  sl<CleanUpOrphanPhotos>()(const NoParams());

  runApp(const FieldVisitsApp());
}
