import 'dart:async';
import 'dart:typed_data';

import 'package:field_visits/core/error/exceptions.dart';
import 'package:field_visits/core/network/connectivity_service.dart';
import 'package:field_visits/features/visits/data/datasources/visit_local_data_source.dart';
import 'package:field_visits/features/visits/data/datasources/visit_photo_local_data_source.dart';
import 'package:field_visits/features/visits/data/datasources/visit_remote_data_source.dart';
import 'package:field_visits/features/visits/data/models/visit_model.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';

final testNow = DateTime(2026, 12, 17, 10, 30);

VisitModel buildVisit({
  String id = 'v1',
  String shopName = 'Murugan Stores',
  VisitOutcome outcome = VisitOutcome.orderPlaced,
  DateTime? createdAt,
  SyncStatus syncStatus = SyncStatus.pending,
}) {
  final at = createdAt ?? testNow;
  return VisitModel(
    id: id,
    shopName: shopName,
    outcome: outcome,
    createdAt: at,
    updatedAt: at,
    syncStatus: syncStatus,
  );
}

/// Local data source kept in memory.
class InMemoryVisitLocalDataSource implements VisitLocalDataSource {
  final Map<String, VisitModel> _visits = {};
  final _changes = StreamController<void>.broadcast();

  List<VisitModel> _sorted() =>
      _visits.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<VisitModel>> getAll() async => _sorted();

  @override
  Future<VisitModel?> getById(String id) async => _visits[id];

  @override
  Future<void> upsert(VisitModel visit) async {
    _visits[visit.id] = visit;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _visits.remove(id);
    _changes.add(null);
  }

  @override
  Stream<List<VisitModel>> watchAll() async* {
    yield _sorted();
    yield* _changes.stream.map((_) => _sorted());
  }
}

class InMemoryPhotoDataSource implements VisitPhotoLocalDataSource {
  final Map<String, Uint8List> photos = {};

  @override
  Future<Uint8List?> get(String visitId) async => photos[visitId];

  @override
  Future<void> put(String visitId, Uint8List bytes) async => photos[visitId] = bytes;

  @override
  Future<void> delete(String visitId) async => photos.remove(visitId);

  @override
  Future<List<String>> listVisitIds() async => photos.keys.toList();
}

/// Remote whose answers the test controls.
class ScriptedRemoteDataSource implements VisitRemoteDataSource {
  ScriptedRemoteDataSource({this.failuresLeft = 0, this.onUpload});

  int failuresLeft;

  /// Runs during the "network call", e.g. to simulate an edit mid-upload.
  Future<void> Function(VisitModel visit)? onUpload;
  final List<String> uploadedIds = [];

  @override
  Future<void> uploadVisit(VisitModel visit) async {
    await onUpload?.call(visit);
    if (failuresLeft > 0) {
      failuresLeft--;
      throw const ServerException('No signal', code: 'NETWORK_UNAVAILABLE');
    }
    uploadedIds.add(visit.id);
  }
}

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this.online = true});

  bool online;
  final _controller = StreamController<bool>.broadcast();

  void emit(bool value) {
    online = value;
    _controller.add(value);
  }

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onStatusChange => _controller.stream;
}
