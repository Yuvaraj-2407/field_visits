import 'dart:typed_data';

import 'package:hive/hive.dart';

import '../../../../../core/error/exceptions.dart';
import '../visit_photo_local_data_source.dart';

Future<VisitPhotoLocalDataSource> createPhotoDataSource() async =>
    HiveVisitPhotoLocalDataSource(await Hive.openLazyBox<Uint8List>('visit_photos'));

/// Web: no file system, so photos live in IndexedDB via a lazy Hive box
/// (read only when shown, so the list stays fast).
class HiveVisitPhotoLocalDataSource implements VisitPhotoLocalDataSource {
  HiveVisitPhotoLocalDataSource(this._box);

  final LazyBox<Uint8List> _box;

  @override
  Future<Uint8List?> get(String visitId) async {
    try {
      return await _box.get(visitId);
    } catch (e) {
      throw CacheException('Could not read photo: $e');
    }
  }

  @override
  Future<void> put(String visitId, Uint8List bytes) async {
    try {
      await _box.put(visitId, bytes);
    } catch (e) {
      throw CacheException('Could not save photo: $e');
    }
  }

  @override
  Future<void> delete(String visitId) async {
    try {
      await _box.delete(visitId);
    } catch (e) {
      throw CacheException('Could not delete photo: $e');
    }
  }

  @override
  Future<List<String>> listVisitIds() async => _box.keys.cast<String>().toList();
}
