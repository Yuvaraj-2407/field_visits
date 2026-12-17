// Picks file storage on mobile/desktop and IndexedDB on web, at compile time.
export 'photo_storage_io.dart' if (dart.library.js_interop) 'photo_storage_web.dart';
