import 'dart:async';

import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/visit_model.dart';

/// CRUD over visits stored on the phone.
abstract interface class VisitLocalDataSource {
  Future<List<VisitModel>> getAll();
  Future<VisitModel?> getById(String id);

  /// Create or update (matched by id).
  Future<void> upsert(VisitModel visit);
  Future<void> delete(String id);

  /// Current list first, then again on every change.
  Stream<List<VisitModel>> watchAll();
}

class HiveVisitLocalDataSource implements VisitLocalDataSource {
  HiveVisitLocalDataSource(this._box);

  final Box<dynamic> _box;

  @override
  Future<List<VisitModel>> getAll() async => _readAll();

  @override
  Future<VisitModel?> getById(String id) async {
    try {
      final raw = _box.get(id);
      return raw == null ? null : VisitModel.fromJson(raw as Map<dynamic, dynamic>);
    } catch (e) {
      throw CacheException('Could not read visit $id: $e');
    }
  }

  @override
  Future<void> upsert(VisitModel visit) async {
    try {
      await _box.put(visit.id, visit.toJson());
    } catch (e) {
      throw CacheException('Could not save visit: $e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _box.delete(id);
    } catch (e) {
      throw CacheException('Could not delete visit: $e');
    }
  }

  /// Emits the current list immediately (even when it's empty), then again
  /// after every change. A plain controller keeps the first value from ever
  /// being delayed or skipped, so the UI never waits on a spinner.
  @override
  Stream<List<VisitModel>> watchAll() {
    StreamSubscription<BoxEvent>? changes;
    late final StreamController<List<VisitModel>> controller;

    void emitCurrent() {
      if (controller.isClosed) return;
      try {
        controller.add(_readAll());
      } catch (e, st) {
        controller.addError(e, st);
      }
    }

    controller = StreamController<List<VisitModel>>(
      onListen: () {
        emitCurrent();
        changes = _box.watch().listen((_) => emitCurrent());
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  List<VisitModel> _readAll() {
    try {
      final visits = _box.values
          .map((raw) => VisitModel.fromJson(raw as Map<dynamic, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return visits;
    } catch (e) {
      throw CacheException('Could not read visits: $e');
    }
  }
}
