import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Hero card: today's counts, everything still waiting, an animated upload ring and a status line.
class SyncSummaryCard extends StatelessWidget {
  const SyncSummaryCard({
    super.key,
    required this.total,
    required this.synced,
    required this.waiting,
  });

  final int total;
  final int synced;

  /// Not uploaded yet, including visits from earlier days.
  final int waiting;

  @override
  Widget build(BuildContext context) {
    final progress = waiting == 0 ? 1.0 : synced / (synced + waiting);
    final allSynced = waiting == 0;
    final l10n = context.l10n;
    // Dark themes use a pale primary; the card needs the deep shade behind white text.
    final primary = context.theme.brightness == Brightness.dark
        ? context.colors.inversePrimary
        : context.colors.primary;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          colors: [primary, Color.lerp(primary, const Color(0xFF7C3AED), 0.6)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft decorative circles.
          const PositionedDirectional(
            top: -40,
            end: -30,
            child: _Bubble(size: 140, opacity: 0.10),
          ),
          const PositionedDirectional(
            bottom: -50,
            start: -20,
            child: _Bubble(size: 120, opacity: 0.07),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Shrinks instead of overflowing with large fonts or long words.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            _Stat(value: total, label: l10n.summaryVisits),
                            const SizedBox(width: AppSpacing.lg),
                            _Stat(value: synced, label: l10n.summaryUploaded),
                            const SizedBox(width: AppSpacing.lg),
                            _Stat(value: waiting, label: l10n.summaryWaiting),
                          ],
                        ),
                      ),
                      AppSpacing.gapMd,
                      AnimatedSwitcher(
                        duration: AppDurations.medium,
                        child: _StatusLine(
                          key: ValueKey(allSynced),
                          allSynced: allSynced,
                          text: allSynced ? l10n.allUploaded : l10n.waitingToUpload(waiting),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapMd,
                _ProgressRing(progress: progress, allSynced: allSynced),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({super.key, required this.allSynced, required this.text});

  final bool allSynced;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs + 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            allSynced ? Icons.cloud_done_rounded : Icons.cloud_upload_outlined,
            size: 16,
            color: allSynced ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              text,
              style: context.textStyles.labelMedium?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Upload progress as a ring with the percentage in the middle.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.progress, required this.allSynced});

  final double progress;
  final bool allSynced;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: progress),
      duration: AppDurations.slow,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox.square(
        dimension: context.scaled(64),
        child: CustomPaint(
          painter: _RingPainter(
            value: value,
            color: allSynced ? const Color(0xFFBBF7D0) : Colors.white,
          ),
          child: Center(
            child: allSynced
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 28)
                : Text(
                    '${(value * 100).round()}%',
                    style: context.textStyles.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<int>(
          tween: IntTween(end: value),
          duration: AppDurations.medium,
          builder: (_, v, __) => Text(
            '$v',
            style: context.textStyles.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          label,
          style: context.textStyles.labelMedium?.copyWith(color: Colors.white70),
        ),
      ],
    );
  }
}
