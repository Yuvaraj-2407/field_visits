import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/sync_report.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repositories/visit_repository.dart';
import '../datasources/visit_local_data_source.dart';
import '../datasources/visit_photo_local_data_source.dart';
import '../datasources/visit_remote_data_source.dart';
import '../models/visit_model.dart';

/// Offline-first: every write goes to Hive first, and the API only ever
/// sees what is already safe on the phone.
class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl({
    required VisitLocalDataSource local,
    required VisitRemoteDataSource remote,
    required VisitPhotoLocalDataSource photos,
    Uuid? uuid,
    DateTime Function()? clock,
  })  : _local = local,
        _remote = remote,
        _photos = photos,
        _uuid = uuid ?? const Uuid(),
        _clock = clock ?? DateTime.now;

  final VisitLocalDataSource _local;
  final VisitRemoteDataSource _remote;
  final VisitPhotoLocalDataSource _photos;
  final Uuid _uuid;
  final DateTime Function() _clock;
  bool _isSyncing = false;

  @override
  Stream<List<Visit>> watchVisits() => _local.watchAll();

  @override
  Future<Result<Visit>> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    String note = '',
    Uint8List? photo,
  }) async {
    final now = _clock();
    final visit = VisitModel(
      id: _uuid.v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: now,
      updatedAt: now,
      hasPhoto: photo != null,
    );
    return _guard(() async {
      // Photo first: a visit never points at a photo that isn't saved.
      if (photo != null) await _photos.put(visit.id, photo);
      await _local.upsert(visit);
      return visit;
    });
  }

  @override
  Future<Result<Visit>> updateVisit(
    Visit visit, {
    Uint8List? photo,
    bool removePhoto = false,
  }) {
    final hasPhoto = photo != null || (visit.hasPhoto && !removePhoto);
    final edited = visit.copyWith(
      shopName: visit.shopName.trim(),
      note: visit.note.trim(),
      updatedAt: _clock(),
      syncStatus: SyncStatus.pending,
      syncAttempts: 0,
      clearSyncError: true,
      hasPhoto: hasPhoto,
    );
    return _guard(() async {
      if (photo != null) {
        await _photos.put(visit.id, photo);
      } else if (removePhoto) {
        await _photos.delete(visit.id);
      }
      await _local.upsert(VisitModel.fromEntity(edited));
      return edited;
    });
  }

  @override
  Future<Uint8List?> getPhoto(String visitId) async {
    try {
      return await _photos.get(visitId);
    } on CacheException {
      return null; // a missing photo should never break the screen
    }
  }

  @override
  Future<void> cleanUpOrphanPhotos() async {
    try {
      final visitIds = (await _local.getAll()).map((v) => v.id).toSet();
      for (final id in await _photos.listVisitIds()) {
        if (!visitIds.contains(id)) await _photos.delete(id);
      }
    } on CacheException {
      // Best effort: try again next launch.
    }
  }

  /// The photo file is kept until the next app start, so Undo can bring the
  /// visit back with its photo. [cleanUpOrphanPhotos] removes it after that.
  @override
  Future<Result<void>> deleteVisit(String id) =>
      _guard(() => _local.delete(id));

  @override
  Future<Result<void>> restoreVisit(Visit visit) =>
      _guard(() => _local.upsert(VisitModel.fromEntity(visit)));

  @override
  Future<SyncReport> syncPendingVisits() async {
    if (_isSyncing) return const SyncReport.empty();
    _isSyncing = true;
    var synced = 0;
    var failed = 0;
    try {
      final queue = (await _local.getAll()).where((v) => !v.isSynced).toList();

      for (final visit in queue) {
        await _local.upsert(
          VisitModel.fromEntity(visit.copyWith(syncStatus: SyncStatus.syncing)),
        );
        try {
          await _remote.uploadVisit(visit);
          if (await _settle(visit, (v) => v.copyWith(
                syncStatus: SyncStatus.synced,
                syncAttempts: visit.syncAttempts + 1,
                clearSyncError: true,
              ))) {
            synced++;
          }
        } on Exception catch (e) {
          failed++;
          await _settle(visit, (v) => v.copyWith(
                syncStatus: SyncStatus.failed,
                syncAttempts: visit.syncAttempts + 1,
                lastSyncError: e is ServerException ? e.message : e.toString(),
              ));
        }
      }

      final waiting = (await _local.getAll()).where((v) => !v.isSynced).toList();
      DateTime? waitingSince;
      for (final visit in waiting) {
        if (waitingSince == null || visit.updatedAt.isBefore(waitingSince)) {
          waitingSince = visit.updatedAt;
        }
      }
      return SyncReport(
        synced: synced,
        failed: failed,
        remaining: waiting.length,
        waitingSince: waitingSince,
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Writes the upload result, unless the visit was edited or deleted while
  /// the upload was in flight. An edited visit goes back to pending, so the
  /// newest version is the one that ends up on the server.
  Future<bool> _settle(Visit sent, Visit Function(Visit) result) async {
    final current = await _local.getById(sent.id);
    if (current == null) return false; // deleted meanwhile
    if (current.updatedAt != sent.updatedAt) {
      await _local.upsert(
        VisitModel.fromEntity(current.copyWith(syncStatus: SyncStatus.pending)),
      );
      return false;
    }
    await _local.upsert(VisitModel.fromEntity(result(current)));
    return true;
  }

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on CacheException catch (e) {
      return Err(CacheFailure(e.message));
    }
  }
}
