import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../pages/photo_viewer_page.dart';

/// Loads a visit's photo once and shows it as a small rounded thumbnail.
/// Tap opens it full screen. Shows [fallback] while loading or if missing.
class VisitPhotoThumbnail extends StatefulWidget {
  const VisitPhotoThumbnail({
    super.key,
    required this.visitId,
    required this.version,
    required this.loadPhoto,
    required this.fallback,
    this.size = 44,
  });

  final String visitId;

  /// Changes when the visit is edited, so a replaced photo is reloaded.
  final Object version;
  final Future<Uint8List?> Function(String visitId) loadPhoto;
  final Widget fallback;
  final double size;

  @override
  State<VisitPhotoThumbnail> createState() => _VisitPhotoThumbnailState();
}

class _VisitPhotoThumbnailState extends State<VisitPhotoThumbnail> {
  late Future<Uint8List?> _photo = widget.loadPhoto(widget.visitId);

  @override
  void didUpdateWidget(covariant VisitPhotoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version || oldWidget.visitId != widget.visitId) {
      _photo = widget.loadPhoto(widget.visitId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final heroTag = 'visit-photo-${widget.visitId}';
    return FutureBuilder<Uint8List?>(
      future: _photo,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return widget.fallback;
        final pixels = (widget.size * MediaQuery.devicePixelRatioOf(context)).round();
        return Semantics(
          button: true,
          label: context.l10n.viewPhoto,
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              PhotoViewerPage.route(bytes: bytes, heroTag: heroTag),
            ),
            child: Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Image.memory(
                  bytes,
                  width: widget.size,
                  height: widget.size,
                  fit: BoxFit.cover,
                  // Decode at thumbnail size: keeps memory low in long lists.
                  cacheWidth: pixels,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
