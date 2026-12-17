import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

enum PhotoSource { camera, gallery }

enum PhotoPickStatus { picked, cancelled, permissionDenied, failed }

class PhotoPickResult {
  const PhotoPickResult._(this.status, [this.bytes]);

  const PhotoPickResult.picked(Uint8List bytes) : this._(PhotoPickStatus.picked, bytes);
  const PhotoPickResult.cancelled() : this._(PhotoPickStatus.cancelled);
  const PhotoPickResult.permissionDenied() : this._(PhotoPickStatus.permissionDenied);
  const PhotoPickResult.failed() : this._(PhotoPickStatus.failed);

  final PhotoPickStatus status;
  final Uint8List? bytes;
}

/// Takes or chooses a photo. Presentation code never touches image_picker.
abstract interface class PhotoPickerService {
  bool supports(PhotoSource source);
  Future<PhotoPickResult> pick(PhotoSource source);

  /// Opens the app's system settings page (after camera/photos access was denied).
  Future<void> openSystemSettings();
}

class ImagePickerPhotoService implements PhotoPickerService {
  final _picker = ImagePicker();

  /// Big enough to read a shop sign, small enough (~150–300 KB) to store
  /// many visits and upload on a weak network.
  static const _maxSide = 1600.0;
  static const _quality = 75;

  static ImageSource _toImageSource(PhotoSource s) =>
      s == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery;

  @override
  bool supports(PhotoSource source) {
    try {
      return _picker.supportsImageSource(_toImageSource(source));
    } catch (_) {
      return source == PhotoSource.gallery;
    }
  }

  /// Camera permission goes through permission_handler on Android & iOS:
  /// check → ask → and if the user chose "don't ask again", report it so the
  /// UI can offer "Open settings".
  ///
  /// The gallery needs no permission: Android 13+ and iOS 14+ use the system
  /// photo picker, which only gives the app the one photo the user picks.
  static bool get _needsCameraPermission =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> _ensureCameraPermission() async {
    var status = await Permission.camera.status;
    if (status.isGranted || status.isLimited) return true;
    if (status.isPermanentlyDenied || status.isRestricted) return false;
    status = await Permission.camera.request();
    return status.isGranted || status.isLimited;
  }

  @override
  Future<PhotoPickResult> pick(PhotoSource source) async {
    if (source == PhotoSource.camera && _needsCameraPermission) {
      try {
        if (!await _ensureCameraPermission()) {
          return const PhotoPickResult.permissionDenied();
        }
      } catch (e) {
        debugPrint('Camera permission check failed: $e');
      }
    }
    try {
      final file = await _picker.pickImage(
        source: _toImageSource(source),
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        imageQuality: _quality,
        requestFullMetadata: false, // no location/EXIF needed, no extra prompt
      );
      if (file == null) return const PhotoPickResult.cancelled();
      return PhotoPickResult.picked(await file.readAsBytes());
    } on PlatformException catch (e) {
      // iOS: camera_access_denied / photo_access_denied
      if (e.code.contains('access_denied')) {
        return const PhotoPickResult.permissionDenied();
      }
      debugPrint('Photo pick failed: ${e.code} ${e.message}');
      return const PhotoPickResult.failed();
    } catch (e) {
      debugPrint('Photo pick failed: $e');
      return const PhotoPickResult.failed();
    }
  }

  @override
  Future<void> openSystemSettings() async {
    if (kIsWeb) return;
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('Could not open settings: $e');
    }
  }
}
