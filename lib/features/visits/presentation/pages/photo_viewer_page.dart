import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Full-screen photo with pinch-to-zoom. Opens with a Hero animation from
/// the thumbnail.
class PhotoViewerPage extends StatelessWidget {
  const PhotoViewerPage({super.key, required this.bytes, required this.heroTag});

  final Uint8List bytes;
  final Object heroTag;

  static Route<void> route({required Uint8List bytes, required Object heroTag}) {
    return PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => PhotoViewerPage(bytes: bytes, heroTag: heroTag),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: GestureDetector(
        onTap: () => Navigator.of(context).maybePop(),
        child: Center(
          child: InteractiveViewer(
            maxScale: 5,
            child: Hero(
              tag: heroTag,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
