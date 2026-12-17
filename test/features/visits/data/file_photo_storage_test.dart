import 'dart:io';
import 'dart:typed_data';

import 'package:field_visits/features/visits/data/datasources/photo_storage/photo_storage_io.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real files on disk, the same as on a phone: photos are .jpg files in the
/// app's documents folder.
void main() {
  late Directory dir;
  late FileVisitPhotoLocalDataSource storage;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('visit_photos_test');
    storage = FileVisitPhotoLocalDataSource(dir);
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('saves a photo as <visitId>.jpg and reads it back', () async {
    final bytes = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3]);

    await storage.put('visit-1', bytes);

    expect(File('${dir.path}${Platform.pathSeparator}visit-1.jpg').existsSync(), isTrue);
    expect(await storage.get('visit-1'), bytes);
    expect(await storage.listVisitIds(), ['visit-1']);
  });

  test('replacing a photo overwrites the file; delete removes it', () async {
    await storage.put('visit-1', Uint8List.fromList([1]));
    await storage.put('visit-1', Uint8List.fromList([2]));
    expect(await storage.get('visit-1'), [2]);

    await storage.delete('visit-1');
    expect(await storage.get('visit-1'), isNull);
    expect(await storage.listVisitIds(), isEmpty);
  });

  test('no temp files are left behind', () async {
    await storage.put('visit-1', Uint8List.fromList([1, 2, 3]));

    final names = dir.listSync().map((e) => e.uri.pathSegments.last);
    expect(names, ['visit-1.jpg']);
  });
}
