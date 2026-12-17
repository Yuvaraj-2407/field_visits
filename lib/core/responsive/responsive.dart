import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Material 3 window size classes.
enum ScreenSize { compact, medium, expanded }

abstract final class Breakpoints {
  /// Below this: phones (portrait).
  static const medium = 600.0;

  /// From this up: tablets landscape, desktop, wide browser windows.
  static const expanded = 1024.0;

  /// Readable width for lists and forms on big screens.
  static const maxContentWidth = 760.0;

  /// Width of the inline form panel in the two-pane layout.
  static const sidePanelWidth = 420.0;

  static ScreenSize of(double width) {
    if (width >= expanded) return ScreenSize.expanded;
    if (width >= medium) return ScreenSize.medium;
    return ScreenSize.compact;
  }
}

extension ResponsiveX on BuildContext {
  /// Uses `MediaQuery.sizeOf`, so it only rebuilds when the size changes.
  double get screenWidth => MediaQuery.sizeOf(this).width;

  ScreenSize get screenSize => Breakpoints.of(screenWidth);

  bool get isCompact => screenSize == ScreenSize.compact;
  bool get isExpanded => screenSize == ScreenSize.expanded;

  /// Scales a size designed for a 390 pt wide phone to this screen: a little
  /// smaller on small phones, a little larger on tablets and desktop.
  double scaled(double size) =>
      size * (MediaQuery.sizeOf(this).shortestSide / 390).clamp(0.85, 1.25);

  /// Picks a value for the current screen size (falls back to smaller sizes).
  T responsive<T>({required T compact, T? medium, T? expanded}) {
    return switch (screenSize) {
      ScreenSize.compact => compact,
      ScreenSize.medium => medium ?? compact,
      ScreenSize.expanded => expanded ?? medium ?? compact,
    };
  }
}

/// Side padding that keeps content at [Breakpoints.maxContentWidth] and
/// centred on wide screens, and at [AppSpacing.md] on phones.
double contentHorizontalPadding(double availableWidth) => math.max(
      AppSpacing.md,
      (availableWidth - Breakpoints.maxContentWidth) / 2,
    );

/// Centres [child] and limits its width.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
