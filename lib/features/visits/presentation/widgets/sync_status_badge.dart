import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/visit.dart';
import 'visit_ui_extensions.dart';

/// Sync status pill that animates between states.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDurations.medium,
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: StatusPill(
        // pending and failed look the same to the user, so don't animate between them.
        key: ValueKey(status == SyncStatus.failed ? SyncStatus.pending : status),
        label: status.label(context.l10n),
        color: status.color,
        leading: status == SyncStatus.syncing
            ? SizedBox(
                width: 11,
                height: 11,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: status.color,
                ),
              )
            : Icon(status.icon),
      ),
    );
  }
}
