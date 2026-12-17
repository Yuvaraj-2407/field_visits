import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';

import '../../features/visits/data/datasources/photo_storage/photo_storage.dart';
import '../../features/visits/data/datasources/visit_local_data_source.dart';
import '../../features/visits/data/datasources/visit_photo_local_data_source.dart';
import '../../features/visits/data/datasources/visit_remote_data_source.dart';
import '../../features/visits/data/repositories/visit_repository_impl.dart';
import '../../features/visits/domain/repositories/visit_repository.dart';
import '../../features/visits/domain/usecases/visit_usecases.dart';
import '../../features/visits/presentation/bloc/visits_bloc.dart';
import '../../features/visits/presentation/cubit/visit_form_cubit.dart';
import '../../features/visits/domain/entities/visit.dart';
import '../config/flavor_config.dart';
import '../constants/app_constants.dart';
import '../media/photo_picker_service.dart';
import '../network/connectivity_service.dart';
import '../notifications/notification_service.dart';
import '../sync/sync_scheduler.dart';
import '../usecase/usecase.dart';

final sl = GetIt.instance;

/// Wires every layer together. The only place that knows concrete classes.
Future<void> configureDependencies(FlavorConfig config) async {
  // Core
  await Hive.initFlutter();
  final visitsBox = await Hive.openBox<dynamic>(AppConstants.visitsBoxName);
  final settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBoxName);

  // Files on mobile/desktop, IndexedDB on web.
  final photos = await createPhotoDataSource();

  final notifications = LocalNotificationService();
  await notifications.init();

  sl
    ..registerSingleton<FlavorConfig>(config)
    ..registerLazySingleton<ConnectivityService>(() => ConnectivityPlusService())
    ..registerSingleton<NotificationService>(notifications)
    ..registerLazySingleton<PhotoPickerService>(() => ImagePickerPhotoService())

    // Settings (app-wide: theme, language, reminders)
    ..registerLazySingleton<SettingsRepository>(() => HiveSettingsRepository(settingsBox))
    ..registerLazySingleton<SettingsCubit>(
      () => SettingsCubit(
        repository: sl(),
        notifications: sl(),
        loadAppVersion: () async {
          final info = await PackageInfo.fromPlatform();
          return '${info.version} (${info.buildNumber})';
        },
      )..loadAppVersion(),
    )

    // Data
    ..registerLazySingleton<VisitLocalDataSource>(
      () => HiveVisitLocalDataSource(visitsBox),
    )
    ..registerLazySingleton<VisitRemoteDataSource>(
      () => MockVisitRemoteDataSource(
        failureRate: config.mockFailureRate,
        latency: config.mockLatency,
        connectivity: sl(),
      ),
    )
    ..registerSingleton<VisitPhotoLocalDataSource>(photos)
    ..registerLazySingleton<VisitRepository>(
      () => VisitRepositoryImpl(local: sl(), remote: sl(), photos: sl()),
    )

    // Domain
    ..registerLazySingleton(() => WatchVisitHistory(sl()))
    ..registerLazySingleton(() => AddVisit(sl()))
    ..registerLazySingleton(() => UpdateVisit(sl()))
    ..registerLazySingleton(() => DeleteVisit(sl()))
    ..registerLazySingleton(() => RestoreVisit(sl()))
    ..registerLazySingleton(() => SyncPendingVisits(sl()))
    ..registerLazySingleton(() => GetVisitPhoto(sl()))
    ..registerLazySingleton(() => CleanUpOrphanPhotos(sl()))

    // Sync engine
    ..registerLazySingleton<SyncScheduler>(
      () => SyncScheduler(
        task: () async {
          final report = await sl<SyncPendingVisits>()(const NoParams());
          // Optional "visits still waiting" notification (Settings → Upload alerts).
          await sl<SettingsCubit>().onSyncFinished(
                report.remaining,
                waitingSince: report.waitingSince,
              );
          return report.remaining;
        },
        connectivity: sl(),
      ),
    )

    // Presentation
    ..registerFactory(
      () => VisitsBloc(
        watchVisitHistory: sl(),
        deleteVisit: sl(),
        restoreVisit: sl(),
        syncScheduler: sl(),
        connectivity: sl(),
      ),
    );
}

/// Form cubit needs the visit being edited (or null for a new one).
VisitFormCubit createVisitFormCubit(Visit? initialVisit) => VisitFormCubit(
      addVisit: sl(),
      updateVisit: sl(),
      getVisitPhoto: sl(),
      photoPicker: sl(),
      onSaved: sl<SyncScheduler>().runNow,
      initialVisit: initialVisit,
    );
