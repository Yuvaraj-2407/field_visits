import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/visit.dart';
import '../cubit/visit_form_cubit.dart';
import 'visit_form.dart';

/// Inline form for the two-pane layout on desktop, web and large tablets.
/// Always visible: logs a new visit, or edits the selected one.
/// Give it a new key per visit so it starts with a fresh cubit and fields.
class VisitFormPanel extends StatelessWidget {
  const VisitFormPanel({
    super.key,
    required this.visit,
    required this.onSaved,
    required this.onCancelEdit,
  });

  /// Null = new visit.
  final Visit? visit;
  final void Function(bool wasEdit) onSaved;
  final VoidCallback onCancelEdit;

  @override
  Widget build(BuildContext context) {
    final isEditing = visit != null;
    return Material(
      color: context.colors.surface,
      child: SafeArea(
        left: false,
        child: BlocProvider(
            create: (_) => createVisitFormCubit(visit),
            child: BlocListener<VisitFormCubit, VisitFormState>(
              listenWhen: (p, c) =>
                  p.status != c.status && c.status == VisitFormStatus.success,
              listener: (_, __) => onSaved(isEditing),
              child: VisitFormFailureListener(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.sm,
                        0,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              isEditing ? context.l10n.editVisit : context.l10n.newVisit,
                              style: context.textStyles.titleLarge,
                            ),
                          ),
                          if (isEditing)
                            IconButton(
                              tooltip: context.l10n.cancel,
                              onPressed: onCancelEdit,
                              icon: const Icon(Icons.close_rounded),
                            ),
                        ],
                      ),
                    ),
                    const Expanded(
                      child: VisitForm(
                        padding: EdgeInsets.all(AppSpacing.lg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ),
      ),
    );
  }
}
