import 'package:bloc_test/bloc_test.dart';
import 'package:field_visits/core/sync/sync_scheduler.dart';
import 'package:field_visits/features/visits/data/repositories/visit_repository_impl.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';
import 'package:field_visits/features/visits/domain/usecases/visit_usecases.dart';
import 'package:field_visits/features/visits/presentation/bloc/visits_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  late InMemoryVisitLocalDataSource local;
  late VisitRepositoryImpl repository;
  late FakeConnectivityService connectivity;

  VisitsBloc buildBloc() => VisitsBloc(
        watchVisitHistory: WatchVisitHistory(repository, clock: () => testNow),
        deleteVisit: DeleteVisit(repository),
        restoreVisit: RestoreVisit(repository),
        syncScheduler: SyncScheduler(
          task: () async => (await repository.syncPendingVisits()).remaining,
          connectivity: connectivity,
          autoRetry: false,
        ),
        connectivity: connectivity,
      );

  setUp(() {
    local = InMemoryVisitLocalDataSource();
    repository = VisitRepositoryImpl(
      local: local,
      remote: ScriptedRemoteDataSource(),
      photos: InMemoryPhotoDataSource(),
      clock: () => testNow,
    );
    connectivity = FakeConnectivityService();
  });

  blocTest<VisitsBloc, VisitsState>(
    'shows every visit, grouped by day',
    setUp: () async {
      await local.upsert(buildVisit(id: 'today'));
      await local.upsert(
        buildVisit(id: 'yesterday', createdAt: testNow.subtract(const Duration(days: 1))),
      );
      final lastWeek = testNow.subtract(const Duration(days: 7));
      await local.upsert(buildVisit(id: 'oldWaiting', createdAt: lastWeek));
      await local.upsert(
        buildVisit(id: 'oldDone', createdAt: lastWeek, syncStatus: SyncStatus.synced),
      );
    },
    build: buildBloc,
    act: (bloc) => bloc.add(const VisitsSubscriptionRequested()),
    expect: () => [
      isA<VisitsState>().having((s) => s.status, 'status', VisitsStatus.loading),
      isA<VisitsState>()
          .having((s) => s.status, 'status', VisitsStatus.success)
          .having((s) => s.visits.map((v) => v.id).toList(), 'ids', ['today'])
          .having(
            (s) => [
              for (final day in s.history.pastDays) [for (final v in day.visits) v.id],
            ],
            'past days',
            [
              ['yesterday'],
              ['oldWaiting', 'oldDone'],
            ],
          )
          .having((s) => s.waitingCount, 'waiting', 3),
    ],
  );

  blocTest<VisitsBloc, VisitsState>(
    'an empty day finishes loading with an empty list',
    build: buildBloc,
    act: (bloc) => bloc.add(const VisitsSubscriptionRequested()),
    expect: () => [
      isA<VisitsState>().having((s) => s.status, 'status', VisitsStatus.loading),
      isA<VisitsState>()
          .having((s) => s.status, 'status', VisitsStatus.success)
          .having((s) => s.visits, 'visits', isEmpty),
    ],
  );

  blocTest<VisitsBloc, VisitsState>(
    'tracks connectivity changes',
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const ConnectivitySubscriptionRequested());
      await Future<void>.delayed(Duration.zero);
      connectivity.emit(false);
    },
    // First the current status (online), then the change (offline).
    expect: () => [
      isA<VisitsState>().having((s) => s.isOnline, 'isOnline', true),
      isA<VisitsState>().having((s) => s.isOnline, 'isOnline', false),
    ],
  );

  blocTest<VisitsBloc, VisitsState>(
    'delete removes the visit at once and keeps it for undo',
    setUp: () => local.upsert(buildVisit(id: 'a')),
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const VisitsSubscriptionRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(VisitDeleted(buildVisit(id: 'a')));
    },
    skip: 2, // loading + initial list
    verify: (bloc) async {
      expect(bloc.state.visits, isEmpty);
      expect(bloc.state.lastDeleted?.id, 'a');
      expect(await local.getAll(), isEmpty);
    },
  );
}
