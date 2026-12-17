import 'dart:typed_data';

/// Shop-front photos, keyed by visit id.
///
/// * Android, iOS, macOS, Windows: real JPEG files in the app's documents
///   folder (`<documents>/visit_photos/<visitId>.jpg`), like any camera app.
/// * Web: the browser has no file system, so photos go to IndexedDB.
///
/// The right one is picked at compile time, see `photo_storage/`.
abstract interface class VisitPhotoLocalDataSource {
  Future<Uint8List?> get(String visitId);
  Future<void> put(String visitId, Uint8List bytes);
  Future<void> delete(String visitId);
  Future<List<String>> listVisitIds();
}
