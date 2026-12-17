import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

extension AppSnackBarX on BuildContext {
  /// Floating snackbar with an optional icon and action. Replaces any shown one.
  void showAppSnackBar(
    String message, {
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.of(this);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          // Flutter keeps snackbars with an action open forever by default.
          persist: false,
          margin: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          content: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: Theme.of(this).colorScheme.onInverseSurface,
                  size: 20,
                ),
                AppSpacing.gapSm,
              ],
              Expanded(child: Text(message)),
            ],
          ),
          action: actionLabel == null
              ? null
              : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
        ),
      );
  }
}
