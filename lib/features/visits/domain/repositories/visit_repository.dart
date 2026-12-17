import 'dart:typed_data';

import '../../../../core/utils/result.dart';
import '../entities/sync_report.dart';
import '../entities/visit.dart';

/// Contract the domain needs. The data layer decides how (Hive + API).
abstract interface class VisitRepository {
  /// All visits, newest first. Emits again on every local change.
  Stream<List<Visit>> watchVisits();

  /// Create: saves locally as pending, with an optional shop-front photo.
  Future<Result<Visit>> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    String note = '',
    Uint8List? photo,
  });

  /// Update: saves the edit locally and marks it pending again.
  /// [photo] replaces the photo; [removePhoto] deletes it; neither keeps it.
  Future<Result<Visit>> updateVisit(
    Visit visit, {
    Uint8List? photo,
    bool removePhoto = false,
  });

  /// The visit's photo bytes, or null if it has none.
  Future<Uint8List?> getPhoto(String visitId);

  /// Deletes photos whose visit no longer exists (e.g. deleted, undo expired).
  Future<void> cleanUpOrphanPhotos();

  /// Delete: removes the visit from the phone.
  Future<Result<void>> deleteVisit(String id);

  /// Puts a deleted visit back exactly as it was (undo).
  Future<Result<void>> restoreVisit(Visit visit);

  /// Uploads every unsynced visit once.
  Future<SyncReport> syncPendingVisits();
}
