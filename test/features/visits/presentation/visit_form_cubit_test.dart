import 'package:field_visits/core/media/photo_picker_service.dart';
import 'package:field_visits/core/sync/sync_scheduler.dart';
import 'package:field_visits/features/visits/data/repositories/visit_repository_impl.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';
import 'package:field_visits/features/visits/domain/usecases/visit_usecases.dart';
import 'package:field_visits/features/visits/presentation/cubit/visit_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  test('saving a visit while online uploads it straight away', () async {
    final local = InMemoryVisitLocalDataSource();
    final remote = ScriptedRemoteDataSource();
    final repository = VisitRepositoryImpl(
      local: local,
      remote: remote,
      photos: InMemoryPhotoDataSource(),
    );
    final scheduler = SyncScheduler(
      task: () async => (await repository.syncPendingVisits()).remaining,
      connectivity: FakeConnectivityService(),
      autoRetry: false,
    );
    final cubit = VisitFormCubit(
      addVisit: AddVisit(repository),
      updateVisit: UpdateVisit(repository),
      getVisitPhoto: GetVisitPhoto(repository),
      photoPicker: ImagePickerPhotoService(),
      onSaved: scheduler.runNow,
    )
      ..shopNameChanged('Murugan Stores')
      ..outcomeChanged(VisitOutcome.orderPlaced);

    await cubit.submit();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(remote.uploadedIds, hasLength(1));
    expect((await local.getAll()).single.syncStatus, SyncStatus.synced);
    await cubit.close();
    await scheduler.dispose();
  });
}
