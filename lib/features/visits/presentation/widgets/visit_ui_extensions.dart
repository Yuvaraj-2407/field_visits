import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/visit.dart';

/// Labels, icons and colours for domain enums. Keeps Flutter out of the domain layer.
extension VisitOutcomeUi on VisitOutcome {
  String label(AppLocalizations l10n) => switch (this) {
        VisitOutcome.orderPlaced => l10n.outcomeOrderPlaced,
        VisitOutcome.followUp => l10n.outcomeFollowUp,
        VisitOutcome.notInterested => l10n.outcomeNotInterested,
        VisitOutcome.shopClosed => l10n.outcomeShopClosed,
      };

  IconData get icon => switch (this) {
        VisitOutcome.orderPlaced => Icons.shopping_bag_outlined,
        VisitOutcome.followUp => Icons.event_repeat_outlined,
        VisitOutcome.notInterested => Icons.do_not_disturb_alt_outlined,
        VisitOutcome.shopClosed => Icons.storefront_outlined,
      };

  Color get color => switch (this) {
        VisitOutcome.orderPlaced => AppColors.success,
        VisitOutcome.followUp => AppColors.info,
        VisitOutcome.notInterested => AppColors.neutral,
        VisitOutcome.shopClosed => AppColors.warning,
      };
}

extension SyncStatusUi on SyncStatus {
  /// Customer wording: a failed upload is simply "waiting"; it retries on its own.
  String label(AppLocalizations l10n) => switch (this) {
        SyncStatus.pending || SyncStatus.failed => l10n.statusWaiting,
        SyncStatus.syncing => l10n.statusUploading,
        SyncStatus.synced => l10n.statusUploaded,
      };

  IconData get icon => switch (this) {
        SyncStatus.pending || SyncStatus.failed => Icons.schedule_rounded,
        SyncStatus.syncing => Icons.cloud_upload_outlined,
        SyncStatus.synced => Icons.cloud_done_rounded,
      };

  Color get color => switch (this) {
        SyncStatus.pending || SyncStatus.failed => AppColors.warning,
        SyncStatus.syncing => AppColors.info,
        SyncStatus.synced => AppColors.success,
      };
}
