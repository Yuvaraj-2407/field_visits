import 'package:flutter/material.dart';

import '../responsive/responsive.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'fade_slide_in.dart';

/// Centered icon + title + message, for empty and error states.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.illustration,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  /// Replaces the round icon, e.g. with the app logo.
  final Widget? illustration;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            illustration ??
            Container(
              width: context.scaled(88),
              height: context.scaled(88),
              decoration: BoxDecoration(
                color: context.colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: context.scaled(40), color: context.colors.primary),
            ),
            AppSpacing.gapLg,
            Text(
              title,
              style: context.textStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            AppSpacing.gapXs,
            Text(
              message,
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[AppSpacing.gapLg, action!],
          ],
        ),
      ),
    );
  }
}
