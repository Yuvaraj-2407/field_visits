import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/visit.dart';
import 'sync_status_badge.dart';
import 'visit_photo_thumbnail.dart';
import 'visit_ui_extensions.dart';

enum _CardAction { edit, delete }

class VisitCard extends StatelessWidget {
  const VisitCard({
    super.key,
    required this.visit,
    this.onTap,
    this.onDelete,
    this.isSelected = false,
    this.loadPhoto,
  });

  final Visit visit;
  final VoidCallback? onTap;

  /// Shows an overflow menu (Edit / Delete) when set. Works with mouse,
  /// keyboard and touch, so delete is reachable on every platform.
  final VoidCallback? onDelete;

  /// Highlighted when it is open in the side panel (wide screens).
  final bool isSelected;

  /// Loads the shop photo; when set and the visit has one, it replaces the
  /// outcome icon as the card's thumbnail.
  final Future<Uint8List?> Function(String visitId)? loadPhoto;

  @override
  Widget build(BuildContext context) {
    final outcome = visit.outcome;
    final l10n = context.l10n;
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(visit.createdAt));
    final thumbnailSize = context.scaled(44);
    final outcomeIcon = Container(
      width: thumbnailSize,
      height: thumbnailSize,
      decoration: BoxDecoration(
        color: outcome.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(outcome.icon, color: outcome.color, size: context.scaled(22)),
    );
    return AppCard(
      onTap: onTap,
      isSelected: isSelected,
      accentColor: outcome.color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (visit.hasPhoto && loadPhoto != null)
            VisitPhotoThumbnail(
              visitId: visit.id,
              version: visit.updatedAt,
              loadPhoto: loadPhoto!,
              fallback: outcomeIcon,
              size: thumbnailSize,
            )
          else
            outcomeIcon,
          AppSpacing.gapSm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        visit.shopName,
                        style: context.textStyles.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    AppSpacing.gapXs,
                    SyncStatusBadge(status: visit.syncStatus),
                    if (onDelete != null)
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: PopupMenuButton<_CardAction>(
                          tooltip: l10n.moreActions,
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          icon: const Icon(Icons.more_vert_rounded),
                          onSelected: (action) {
                            switch (action) {
                              case _CardAction.edit:
                                onTap?.call();
                              case _CardAction.delete:
                                onDelete?.call();
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: _CardAction.edit,
                              child: ListTile(
                                leading: const Icon(Icons.edit_outlined),
                                title: Text(l10n.edit),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            PopupMenuItem(
                              value: _CardAction.delete,
                              child: ListTile(
                                leading: const Icon(Icons.delete_outline_rounded),
                                title: Text(l10n.delete),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${outcome.label(l10n)}  ·  $time',
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                if (visit.note.isNotEmpty) ...[
                  AppSpacing.gapXs,
                  Text(
                    visit.note,
                    style: context.textStyles.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
