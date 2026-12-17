import 'dart:async';
import 'dart:typed_data';

import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/result.dart';
import '../entities/sync_report.dart';
import '../entities/visit.dart';
import '../entities/visit_history.dart';
import '../repositories/visit_repository.dart';

/// Streams every visit on the phone, grouped by day.
class WatchVisitHistory implements UseCase<Stream<VisitHistory>, NoParams> {
  WatchVisitHistory(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final VisitRepository _repository;
  final DateTime Function() _clock;

  @override
  Stream<VisitHistory> call(NoParams params) {
    late final StreamController<VisitHistory> controller;
    StreamSubscription<List<Visit>>? changes;
    Timer? dayCheck;
    var latest = const <Visit>[];
    var shownDay = _clock();

    void emit() {
      shownDay = _clock();
      controller.add(VisitHistory.from(latest, shownDay));
    }

    controller = StreamController<VisitHistory>(
      onListen: () {
        changes = _repository.watchVisits().listen(
          (visits) {
            latest = visits;
            emit();
          },
          onError: controller.addError,
        );
        // An app left open overnight moves "today" to "yesterday" by itself.
        dayCheck = Timer.periodic(const Duration(minutes: 1), (_) {
          if (!AppDateUtils.isSameDay(shownDay, _clock())) emit();
        });
      },
      onCancel: () async {
        dayCheck?.cancel();
        await changes?.cancel();
      },
    );
    return controller.stream;
  }
}

class AddVisitParams {
  const AddVisitParams({
    required this.shopName,
    required this.outcome,
    this.note = '',
    this.photo,
  });

  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final Uint8List? photo;
}

class AddVisit implements UseCase<Future<Result<Visit>>, AddVisitParams> {
  AddVisit(this._repository);

  final VisitRepository _repository;

  @override
  Future<Result<Visit>> call(AddVisitParams params) => _repository.addVisit(
        shopName: params.shopName,
        outcome: params.outcome,
        note: params.note,
        photo: params.photo,
      );
}

class UpdateVisitParams {
  const UpdateVisitParams(this.visit, {this.photo, this.removePhoto = false});

  final Visit visit;

  /// New photo, if the user picked one.
  final Uint8List? photo;
  final bool removePhoto;
}

class UpdateVisit implements UseCase<Future<Result<Visit>>, UpdateVisitParams> {
  UpdateVisit(this._repository);

  final VisitRepository _repository;

  @override
  Future<Result<Visit>> call(UpdateVisitParams params) => _repository.updateVisit(
        params.visit,
        photo: params.photo,
        removePhoto: params.removePhoto,
      );
}

class GetVisitPhoto implements UseCase<Future<Uint8List?>, String> {
  GetVisitPhoto(this._repository);

  final VisitRepository _repository;

  @override
  Future<Uint8List?> call(String visitId) => _repository.getPhoto(visitId);
}

class CleanUpOrphanPhotos implements UseCase<Future<void>, NoParams> {
  CleanUpOrphanPhotos(this._repository);

  final VisitRepository _repository;

  @override
  Future<void> call(NoParams params) => _repository.cleanUpOrphanPhotos();
}

class DeleteVisit implements UseCase<Future<Result<void>>, String> {
  DeleteVisit(this._repository);

  final VisitRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.deleteVisit(id);
}

class RestoreVisit implements UseCase<Future<Result<void>>, Visit> {
  RestoreVisit(this._repository);

  final VisitRepository _repository;

  @override
  Future<Result<void>> call(Visit visit) => _repository.restoreVisit(visit);
}

class SyncPendingVisits implements UseCase<Future<SyncReport>, NoParams> {
  SyncPendingVisits(this._repository);

  final VisitRepository _repository;

  @override
  Future<SyncReport> call(NoParams params) => _repository.syncPendingVisits();
}
