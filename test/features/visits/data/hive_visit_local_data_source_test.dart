import 'dart:io';

import 'package:field_visits/features/visits/data/datasources/visit_local_data_source.dart';
import 'package:field_visits/features/visits/data/models/visit_model.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import '../../../helpers/fakes.dart';

/// Runs the real Hive storage against a temp folder: proves visits are
/// persisted, and that CRUD round-trips every field.
void main() {
  late Directory dir;
  late Box<dynamic> box;
  late HiveVisitLocalDataSource dataSource;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('field_visits_test');
    Hive.init(dir.path);
    box = await Hive.openBox<dynamic>('visits_test');
    dataSource = HiveVisitLocalDataSource(box);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('create and read back every field', () async {
    final visit = buildVisit(outcome: VisitOutcome.shopClosed)
        .copyWith(note: 'Shutter down', syncStatus: SyncStatus.failed, syncAttempts: 2);

    await dataSource.upsert(VisitModel.fromEntity(visit));

    final stored = await dataSource.getById(visit.id);
    expect(stored, isNotNull);
    expect(stored!.outcome, VisitOutcome.shopClosed);
    expect(stored.note, 'Shutter down');
    expect(stored.syncStatus, SyncStatus.failed);
    expect(stored.syncAttempts, 2);
  });

  test('visits survive closing and reopening the box (app restart)', () async {
    await dataSource.upsert(buildVisit(id: 'a'));
    await box.close();

    final reopened = await Hive.openBox<dynamic>('visits_test');
    final visits = await HiveVisitLocalDataSource(reopened).getAll();

    expect(visits.map((v) => v.id), ['a']);
  });

  test('update replaces by id, delete removes', () async {
    await dataSource.upsert(buildVisit(id: 'a', shopName: 'Old name'));
    await dataSource.upsert(buildVisit(id: 'a', shopName: 'New name'));
    expect((await dataSource.getAll()).single.shopName, 'New name');

    await dataSource.delete('a');
    expect(await dataSource.getAll(), isEmpty);
  });

  test('watchAll emits an empty list right away, then each change', () async {
    final emitted = <int>[];
    final sub = dataSource.watchAll().listen((visits) => emitted.add(visits.length));

    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(emitted, [0], reason: 'an empty day must not leave the UI loading');

    await dataSource.upsert(buildVisit(id: 'a'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(emitted.last, 1);

    await sub.cancel();
  });

  test('getAll returns newest first', () async {
    await dataSource.upsert(buildVisit(id: 'old', createdAt: testNow));
    await dataSource.upsert(
      buildVisit(id: 'new', createdAt: testNow.add(const Duration(hours: 1))),
    );

    expect((await dataSource.getAll()).map((v) => v.id), ['new', 'old']);
  });
}
