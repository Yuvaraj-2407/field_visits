import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The Field Visits logo: a map pin with a check mark (a visit, logged) on
/// an indigo → violet tile. Drawn in code so it is sharp at any size and
/// can be animated; the launcher icon PNGs use the same geometry.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 96,
    this.pinDrop = 1,
    this.checkProgress = 1,
    this.showTile = true,
  });

  final double size;

  /// 0 → pin floats above its spot, 1 → pin has landed.
  final double pinDrop;

  /// 0 → no check mark, 1 → check mark fully drawn.
  final double checkProgress;

  /// False draws only the pin (in brand colour), e.g. on a coloured header.
  final bool showTile;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _LogoPainter(
          pinDrop: pinDrop.clamp(0.0, 1.0),
          checkProgress: checkProgress.clamp(0.0, 1.0),
          showTile: showTile,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({
    required this.pinDrop,
    required this.checkProgress,
    required this.showTile,
  });

  final double pinDrop;
  final double checkProgress;
  final bool showTile;

  static const _violet = Color(0xFF7C3AED);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;

    if (showTile) {
      final tile = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.28));
      canvas.drawRRect(
        tile,
        Paint()
          ..shader = const LinearGradient(
            colors: [AppColors.brand, _violet],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(Offset.zero & size),
      );
    }

    final pinColor = showTile ? Colors.white : AppColors.brand;
    final checkColor = showTile ? AppColors.brand : Colors.white;

    final cx = s / 2;
    final restingCy = s * 0.40;
    final cy = restingCy - (1 - pinDrop) * s * 0.18;
    final r = s * 0.20;
    final tipY = cy + s * 0.36;

    // Ground shadow grows as the pin lands.
    final groundY = restingCy + s * 0.36;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY),
        width: s * 0.24 * (0.4 + 0.6 * pinDrop),
        height: s * 0.05 * (0.4 + 0.6 * pinDrop),
      ),
      Paint()..color = pinColor.withValues(alpha: 0.28 * pinDrop),
    );

    // Pin = circle + triangle down to the tip (tangent points).
    final phi = math.acos(r / (tipY - cy));
    final pin = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r))
      ..moveTo(cx - r * math.sin(phi), cy + r * math.cos(phi))
      ..lineTo(cx + r * math.sin(phi), cy + r * math.cos(phi))
      ..lineTo(cx, tipY)
      ..close();
    canvas.drawPath(pin, Paint()..color = pinColor);

    // Check mark, drawn progressively.
    if (checkProgress > 0) {
      final check = Path()
        ..moveTo(cx - s * 0.085, cy + s * 0.005)
        ..lineTo(cx - s * 0.02, cy + s * 0.07)
        ..lineTo(cx + s * 0.095, cy - s * 0.06);
      final partial = Path();
      final metrics = check.computeMetrics().toList();
      final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
      var remaining = total * checkProgress;
      for (final m in metrics) {
        final take = math.min(remaining, m.length);
        partial.addPath(m.extractPath(0, take), Offset.zero);
        remaining -= take;
        if (remaining <= 0) break;
      }
      canvas.drawPath(
        partial,
        Paint()
          ..color = checkColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.05
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.pinDrop != pinDrop ||
      old.checkProgress != checkProgress ||
      old.showTile != showTile;
}
