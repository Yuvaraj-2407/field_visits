import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/responsive/responsive.dart';
import '../../domain/entities/visit.dart';
import '../cubit/visit_form_cubit.dart';
import '../widgets/visit_form.dart';

/// Screen 2 on phones and tablets: create or edit a visit. Pops `true` once saved.
/// (On wide screens the same form is shown inline, see VisitFormPanel.)
class VisitFormPage extends StatelessWidget {
  const VisitFormPage({super.key, this.initialVisit});

  final Visit? initialVisit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => createVisitFormCubit(initialVisit),
      child: BlocListener<VisitFormCubit, VisitFormState>(
        listenWhen: (p, c) => p.status != c.status && c.status == VisitFormStatus.success,
        listener: (context, _) => Navigator.of(context).pop(true),
        child: VisitFormFailureListener(
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                initialVisit == null ? context.l10n.newVisit : context.l10n.editVisit,
              ),
            ),
            body: const SafeArea(
              child: ResponsiveCenter(
                maxWidth: 640,
                child: VisitForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
