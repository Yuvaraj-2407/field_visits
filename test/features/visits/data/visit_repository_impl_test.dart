import 'dart:typed_data';

import 'package:field_visits/features/visits/data/repositories/visit_repository_impl.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  late InMemoryVisitLocalDataSource local;
  late ScriptedRemoteDataSource remote;
  late InMemoryPhotoDataSource photos;
  late VisitRepositoryImpl repository;

  setUp(() {
    local = InMemoryVisitLocalDataSource();
    remote = ScriptedRemoteDataSource();
    photos = InMemoryPhotoDataSource();
    repository = VisitRepositoryImpl(
      local: local,
      remote: remote,
      photos: photos,
      clock: () => testNow,
    );
  });

  group('CRUD', () {
    test('addVisit saves locally as pending, trimmed', () async {
      final result = await repository.addVisit(
        shopName: '  Murugan Stores ',
        outcome: VisitOutcome.followUp,
        note: ' call back ',
      );

      expect(result.isOk, isTrue);
      final saved = (await local.getAll()).single;
      expect(saved.shopName, 'Murugan Stores');
      expect(saved.note, 'call back');
      expect(saved.syncStatus, SyncStatus.pending);
      expect(remote.uploadedIds, isEmpty, reason: 'saving never waits for the network');
    });

    test('updateVisit marks a synced visit pending again', () async {
      await local.upsert(buildVisit(syncStatus: SyncStatus.synced));
      final visit = (await local.getAll()).single;

      await repository.updateVisit(visit.copyWith(note: 'Wants 2 cases'));

      final updated = (await local.getAll()).single;
      expect(updated.note, 'Wants 2 cases');
      expect(updated.syncStatus, SyncStatus.pending);
    });

    test('deleteVisit then restoreVisit brings it back unchanged', () async {
      final visit = buildVisit(syncStatus: SyncStatus.synced);
      await local.upsert(visit);

      await repository.deleteVisit(visit.id);
      expect(await local.getAll(), isEmpty);

      await repository.restoreVisit(visit);
      expect((await local.getAll()).single, visit);
    });
  });

  group('photos', () {
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);

    test('addVisit with a photo stores it and marks hasPhoto', () async {
      final result = await repository.addVisit(
        shopName: 'Murugan Stores',
        outcome: VisitOutcome.orderPlaced,
        photo: jpeg,
      );

      final visit = (await local.getAll()).single;
      expect(result.isOk, isTrue);
      expect(visit.hasPhoto, isTrue);
      expect(await repository.getPhoto(visit.id), jpeg);
    });

    test('updateVisit can replace or remove the photo', () async {
      await repository.addVisit(
        shopName: 'Murugan Stores',
        outcome: VisitOutcome.orderPlaced,
        photo: jpeg,
      );
      final visit = (await local.getAll()).single;
      final newer = Uint8List.fromList([9, 9, 9]);

      await repository.updateVisit(visit, photo: newer);
      expect(await repository.getPhoto(visit.id), newer);

      await repository.updateVisit(visit, removePhoto: true);
      expect(await repository.getPhoto(visit.id), isNull);
      expect((await local.getAll()).single.hasPhoto, isFalse);
    });

    test('editing other fields keeps the photo', () async {
      await repository.addVisit(
        shopName: 'Murugan Stores',
        outcome: VisitOutcome.orderPlaced,
        photo: jpeg,
      );
      final visit = (await local.getAll()).single;

      await repository.updateVisit(visit.copyWith(note: 'call back'));

      expect((await local.getAll()).single.hasPhoto, isTrue);
      expect(await repository.getPhoto(visit.id), jpeg);
    });

    test('delete keeps the photo for Undo; clean-up removes it later', () async {
      await repository.addVisit(
        shopName: 'Murugan Stores',
        outcome: VisitOutcome.orderPlaced,
        photo: jpeg,
      );
      final visit = (await local.getAll()).single;

      await repository.deleteVisit(visit.id);
      expect(photos.photos, contains(visit.id), reason: 'Undo needs it');

      await repository.cleanUpOrphanPhotos();
      expect(photos.photos, isEmpty);
    });
  });

  group('syncPendingVisits', () {
    test('uploads pending visits and marks them synced', () async {
      await local.upsert(buildVisit(id: 'a'));
      await local.upsert(buildVisit(id: 'b'));

      final report = await repository.syncPendingVisits();

      expect(report.synced, 2);
      expect(report.remaining, 0);
      expect((await local.getAll()).every((v) => v.isSynced), isTrue);
    });

    test('a failed upload keeps the visit, marks it failed with the error', () async {
      remote.failuresLeft = 1;
      await local.upsert(buildVisit());

      final report = await repository.syncPendingVisits();

      expect(report.failed, 1);
      expect(report.remaining, 1);
      final visit = (await local.getAll()).single;
      expect(visit.syncStatus, SyncStatus.failed);
      expect(visit.syncAttempts, 1);
      expect(visit.lastSyncError, 'No signal');
    });

    test('a failed visit syncs on the next pass', () async {
      remote.failuresLeft = 1;
      await local.upsert(buildVisit());

      await repository.syncPendingVisits();
      final report = await repository.syncPendingVisits();

      expect(report.remaining, 0);
      expect((await local.getAll()).single.syncAttempts, 2);
    });

    test('synced visits are never uploaded twice', () async {
      await local.upsert(buildVisit());

      await repository.syncPendingVisits();
      await repository.syncPendingVisits();

      expect(remote.uploadedIds, ['v1']);
    });

    test('an edit made during the upload is not overwritten', () async {
      // The visit was created at testNow; the edit happens a minute later.
      repository = VisitRepositoryImpl(
        local: local,
        remote: remote,
        photos: photos,
        clock: () => testNow.add(const Duration(minutes: 1)),
      );
      await local.upsert(buildVisit());
      remote.onUpload = (visit) async {
        final current = (await local.getById(visit.id))!;
        await repository.updateVisit(current.copyWith(note: 'edited mid-upload'));
      };

      final report = await repository.syncPendingVisits();

      final visit = (await local.getAll()).single;
      expect(visit.note, 'edited mid-upload');
      expect(visit.syncStatus, SyncStatus.pending, reason: 'newest version still needs to go up');
      expect(report.remaining, 1);
    });
  });
}
