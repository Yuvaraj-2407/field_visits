import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/visit.dart';
import 'visit_ui_extensions.dart';

/// Outcome tiles: a 2×2 grid, or one row of 4 when there is room. The selected tile animates its colour and border.
class OutcomeSelector extends StatelessWidget {
  const OutcomeSelector({
    super.key,
    required this.selected,
    required this.onSelected,
    this.errorText,
  });

  final VisitOutcome? selected;
  final ValueChanged<VisitOutcome> onSelected;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // 2 columns on phones / narrow panels, 4 in one row when wide.
            final columns = constraints.maxWidth >= 560 ? 4 : 2;
            final tileWidth =
                (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final outcome in VisitOutcome.values)
                  SizedBox(
                    width: tileWidth,
                    child: _OutcomeTile(
                      outcome: outcome,
                      isSelected: outcome == selected,
                      onTap: () => onSelected(outcome),
                    ),
                  ),
              ],
            );
          },
        ),
        AnimatedSize(
          duration: AppDurations.fast,
          child: errorText == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    errorText!,
                    style: context.textStyles.bodySmall?.copyWith(
                      color: context.colors.error,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _OutcomeTile extends StatelessWidget {
  const _OutcomeTile({
    required this.outcome,
    required this.isSelected,
    required this.onTap,
  });

  final VisitOutcome outcome;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = outcome.color;
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.12)
                : context.colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isSelected ? color : context.colors.outlineVariant,
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              // The check replaces the icon, so the label keeps the full width.
              AnimatedSwitcher(
                duration: AppDurations.fast,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Icon(
                  isSelected ? Icons.check_circle_rounded : outcome.icon,
                  key: ValueKey(isSelected),
                  color: color,
                  size: 22,
                ),
              ),
              AppSpacing.gapXs,
              Expanded(
                child: Text(
                  outcome.label(context.l10n),
                  style: context.textStyles.labelLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
