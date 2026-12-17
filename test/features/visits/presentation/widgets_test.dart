import 'package:field_visits/core/l10n/app_localizations.dart';
import 'package:field_visits/core/theme/app_theme.dart';
import 'package:field_visits/features/visits/domain/entities/visit.dart';
import 'package:field_visits/features/visits/presentation/widgets/outcome_selector.dart';
import 'package:field_visits/features/visits/presentation/widgets/visit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    );

void main() {
  testWidgets('VisitCard shows shop, outcome, note and sync status', (tester) async {
    final visit = buildVisit(syncStatus: SyncStatus.synced).copyWith(note: 'Wants 2 cases');

    await tester.pumpWidget(_wrap(VisitCard(visit: visit)));
    await tester.pumpAndSettle();

    expect(find.text('Murugan Stores'), findsOneWidget);
    expect(find.textContaining('Order placed'), findsOneWidget);
    expect(find.text('Wants 2 cases'), findsOneWidget);
    expect(find.text('Uploaded'), findsOneWidget);
  });

  testWidgets('a failed upload reads as "Waiting", with no technical error', (tester) async {
    final visit = buildVisit().copyWith(
      syncStatus: SyncStatus.failed,
      syncAttempts: 3,
      lastSyncError: 'No signal',
    );

    await tester.pumpWidget(_wrap(VisitCard(visit: visit)));
    await tester.pumpAndSettle();

    expect(find.text('Waiting'), findsOneWidget);
    expect(find.textContaining('No signal'), findsNothing);
    expect(find.textContaining('tries'), findsNothing);
  });

  testWidgets('VisitCard is translated (Tamil)', (tester) async {
    final visit = buildVisit(syncStatus: SyncStatus.synced);

    await tester.pumpWidget(_wrap(VisitCard(visit: visit), locale: const Locale('ta')));
    await tester.pumpAndSettle();

    expect(find.text('பதிவேற்றப்பட்டது'), findsOneWidget);
    expect(find.textContaining('ஆர்டர் கிடைத்தது'), findsOneWidget);
  });

  testWidgets('OutcomeSelector reports the tapped outcome', (tester) async {
    VisitOutcome? picked;

    await tester.pumpWidget(
      _wrap(OutcomeSelector(selected: null, onSelected: (o) => picked = o)),
    );
    await tester.tap(find.text('Shop closed'));
    await tester.pumpAndSettle();

    expect(picked, VisitOutcome.shopClosed);
  });
}
