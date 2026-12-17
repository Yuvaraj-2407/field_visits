import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/app_settings.dart';
import 'settings_ui_extensions.dart';

/// Row of colour dots; the selected one grows and shows a tick.
class AccentColorPicker extends StatelessWidget {
  const AccentColorPicker({super.key, required this.selected, required this.onSelected});

  final AccentColor selected;
  final ValueChanged<AccentColor> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final accent in AccentColor.values)
          Semantics(
            button: true,
            selected: accent == selected,
            label: accent.name,
            child: GestureDetector(
              onTap: () => onSelected(accent),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent == selected ? context.colors.onSurface : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: AnimatedScale(
                  scale: accent == selected ? 1 : 0,
                  duration: AppDurations.fast,
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Seven toggle chips, Monday first, labelled in the current language.
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onToggle,
    this.enabled = true,
  });

  /// 1 = Monday … 7 = Sunday.
  final List<int> selected;
  final ValueChanged<int> onToggle;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // narrowWeekdays starts on Sunday: index 0 = Sun … 6 = Sat.
    final names = MaterialLocalizations.of(context).narrowWeekdays;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Shrink slightly on narrow phones so the week always fits one row.
        final size = math.min(40.0, (constraints.maxWidth - AppSpacing.xs * 6) / 7);
        return Row(
          spacing: AppSpacing.xs,
          children: [
            for (var day = 1; day <= 7; day++)
              _DayChip(
                label: names[day % 7],
                size: size,
                isSelected: selected.contains(day),
                onTap: enabled ? () => onToggle(day) : null,
              ),
          ],
        );
      },
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.size,
    required this.isSelected,
    this.onTap,
  });

  final String label;
  final double size;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: isSelected ? colors.primary : colors.outlineVariant),
        ),
        child: Text(
          label,
          style: context.textStyles.labelLarge?.copyWith(
            color: isSelected ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }
}

/// System / Light / Dark segmented control.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key, required this.selected, required this.onSelected});

  final ThemePreference selected;
  final ValueChanged<ThemePreference> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemePreference>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        ),
        segments: [
          for (final t in ThemePreference.values)
            ButtonSegment(
              value: t,
              icon: Icon(t.icon, size: 18),
              // One line in every language; long words shrink instead of breaking.
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(t.label(l10n), maxLines: 1, softWrap: false),
              ),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (set) => onSelected(set.first),
      ),
    );
  }
}
