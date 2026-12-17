import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_logo.dart';

/// Short animated intro: the pin drops, the check draws, then the name,
/// tagline and four feature chips appear. ~1.7 s, tap to skip.
/// Respects "reduce motion" (jumps straight to the end).
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  bool _leaving = false;

  Animation<double> _interval(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _controller, curve: Interval(begin, end, curve: curve));

  late final _tile = _interval(0.0, 0.30, Curves.easeOutBack);
  late final _drop = _interval(0.12, 0.45, Curves.bounceOut);
  late final _check = _interval(0.42, 0.62);
  late final _title = _interval(0.48, 0.72);
  late final _tagline = _interval(0.58, 0.82);
  late final _chips = [
    for (var i = 0; i < 4; i++) _interval(0.62 + i * 0.07, 0.86 + i * 0.035),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      Future<void>.delayed(const Duration(milliseconds: 600), _goHome);
    } else {
      _controller.forward().whenComplete(
            () => Future<void>.delayed(const Duration(milliseconds: 450), _goHome),
          );
    }
  }

  void _goHome() {
    if (!mounted || _leaving) return;
    _leaving = true;
    Navigator.of(context).pushReplacementNamed(AppRoutes.visits);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final features = [
      (Icons.wifi_off_rounded, l10n.featureOffline),
      (Icons.cloud_sync_outlined, l10n.featureAutoSync),
      (Icons.photo_camera_outlined, l10n.featurePhotos),
      (Icons.notifications_active_outlined, l10n.featureReminders),
    ];

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goHome,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.35),
              radius: 1.1,
              colors: [
                context.colors.primaryContainer.withValues(alpha: 0.55),
                context.theme.scaffoldBackgroundColor,
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.6 + 0.4 * _tile.value,
                        child: Opacity(
                          opacity: _tile.value.clamp(0.0, 1.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(34),
                              boxShadow: [
                                BoxShadow(
                                  color: context.colors.primary.withValues(alpha: 0.30),
                                  blurRadius: 32,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: AppLogo(
                              size: context.scaled(120),
                              pinDrop: _drop.value,
                              checkProgress: _check.value,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _FadeUp(
                        animation: _title,
                        child: Text(
                          l10n.appName,
                          style: context.textStyles.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      AppSpacing.gapXs,
                      _FadeUp(
                        animation: _tagline,
                        child: Text(
                          l10n.splashTagline,
                          textAlign: TextAlign.center,
                          style: context.textStyles.bodyLarge?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (var i = 0; i < features.length; i++)
                            _FadeUp(
                              animation: _chips[i],
                              child: _FeatureChip(icon: features[i].$1, label: features[i].$2),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FadeUp extends StatelessWidget {
  const _FadeUp({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = animation.value;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: context.colors.primary),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: context.textStyles.labelLarge),
        ],
      ),
    );
  }
}
