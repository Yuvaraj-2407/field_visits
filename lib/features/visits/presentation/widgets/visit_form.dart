import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../cubit/visit_form_cubit.dart';
import 'outcome_selector.dart';
import 'photo_field.dart';

/// The visit form fields + save button. Needs a [VisitFormCubit] above it.
///
/// Used full screen on phones ([VisitFormPage]) and as the inline side
/// panel on wide screens ([VisitFormPanel]); the caller decides what
/// happens on success.
class VisitForm extends StatelessWidget {
  const VisitForm({super.key, this.padding = const EdgeInsets.all(AppSpacing.md)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VisitFormCubit>();
    final initial = cubit.state;
    final l10n = context.l10n;

    return ListView(
      padding: padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        FadeSlideIn(
          index: 0,
          child: BlocSelector<VisitFormCubit, VisitFormState, bool>(
            selector: (s) => s.showShopNameError,
            builder: (context, showError) => AppTextField(
              key: const Key('shopNameField'),
              label: l10n.shopName,
              hint: l10n.shopNameHint,
              initialValue: initial.shopName,
              prefixIcon: Icons.storefront_outlined,
              errorText: showError ? l10n.shopNameRequired : null,
              maxLength: AppConstants.shopNameMaxLength,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: cubit.shopNameChanged,
            ),
          ),
        ),
        AppSpacing.gapLg,
        FadeSlideIn(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.outcome, style: context.textStyles.titleSmall),
              AppSpacing.gapXs,
              BlocBuilder<VisitFormCubit, VisitFormState>(
                buildWhen: (p, c) =>
                    p.outcome != c.outcome || p.showOutcomeError != c.showOutcomeError,
                builder: (context, state) => OutcomeSelector(
                  selected: state.outcome,
                  errorText: state.showOutcomeError ? l10n.outcomeRequired : null,
                  onSelected: cubit.outcomeChanged,
                ),
              ),
            ],
          ),
        ),
        AppSpacing.gapLg,
        FadeSlideIn(
          index: 2,
          child: AppTextField(
            key: const Key('noteField'),
            label: l10n.note,
            hint: l10n.noteHint,
            initialValue: initial.note,
            maxLines: 4,
            maxLength: AppConstants.noteMaxLength,
            onChanged: cubit.noteChanged,
          ),
        ),
        AppSpacing.gapLg,
        const FadeSlideIn(index: 3, child: PhotoField()),
        AppSpacing.gapMd,
        FadeSlideIn(
          index: 3,
          child: Row(
            children: [
              Icon(
                Icons.offline_bolt_outlined,
                size: 18,
                color: context.colors.onSurfaceVariant,
              ),
              AppSpacing.gapXs,
              Expanded(
                child: Text(
                  l10n.worksOfflineHint,
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        AppSpacing.gapLg,
        FadeSlideIn(
          index: 4,
          child: BlocSelector<VisitFormCubit, VisitFormState, bool>(
            selector: (s) => s.isSubmitting,
            builder: (context, submitting) => AppButton(
              key: const Key('saveVisitButton'),
              label: initial.isEditing ? l10n.saveChanges : l10n.saveVisit,
              icon: Icons.check_rounded,
              isLoading: submitting,
              onPressed: cubit.submit,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows a friendly snackbar when saving fails. Shared by the page and the panel.
/// (Technical details stay in the logs; customers see plain language.)
class VisitFormFailureListener extends StatelessWidget {
  const VisitFormFailureListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<VisitFormCubit, VisitFormState>(
      listenWhen: (p, c) => p.status != c.status && c.status == VisitFormStatus.failure,
      listener: (context, _) => context.showAppSnackBar(
        context.l10n.genericError,
        icon: Icons.error_outline_rounded,
      ),
      child: child,
    );
  }
}
