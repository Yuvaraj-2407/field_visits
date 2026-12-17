import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../../../../../core/error/exceptions.dart';
import '../visit_photo_local_data_source.dart';

Future<VisitPhotoLocalDataSource> createPhotoDataSource() =>
    FileVisitPhotoLocalDataSource.create();

/// Photos as JPEG files in the app's private documents folder.
/// They survive restarts, and are removed when the app is uninstalled.
class FileVisitPhotoLocalDataSource implements VisitPhotoLocalDataSource {
  FileVisitPhotoLocalDataSource(this._dir);

  static const folderName = 'visit_photos';
  final Directory _dir;

  static Future<FileVisitPhotoLocalDataSource> create() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}$folderName');
    await dir.create(recursive: true);
    return FileVisitPhotoLocalDataSource(dir);
  }

  File _fileFor(String visitId) =>
      File('${_dir.path}${Platform.pathSeparator}$visitId.jpg');

  @override
  Future<Uint8List?> get(String visitId) async {
    try {
      final file = _fileFor(visitId);
      return await file.exists() ? await file.readAsBytes() : null;
    } catch (e) {
      throw CacheException('Could not read photo: $e');
    }
  }

  /// Writes to a temp file first, then renames: a crash mid-write can never
  /// leave a half-written photo behind.
  @override
  Future<void> put(String visitId, Uint8List bytes) async {
    try {
      final target = _fileFor(visitId);
      final temp = File('${target.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
    } catch (e) {
      throw CacheException('Could not save photo: $e');
    }
  }

  @override
  Future<void> delete(String visitId) async {
    try {
      final file = _fileFor(visitId);
      if (await file.exists()) await file.delete();
    } catch (e) {
      throw CacheException('Could not delete photo: $e');
    }
  }

  @override
  Future<List<String>> listVisitIds() async {
    if (!await _dir.exists()) return const [];
    return _dir
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((name) => name.endsWith('.jpg'))
        .map((name) => name.substring(0, name.length - 4))
        .toList();
  }
}
