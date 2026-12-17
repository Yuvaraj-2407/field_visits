import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

/// Lets mouse and trackpad drag scroll views too, so pull-to-refresh and
/// swipe gestures work on web, macOS and Windows, not only on touch screens.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
      };
}
