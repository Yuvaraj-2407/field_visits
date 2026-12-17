import 'package:field_visits/core/theme/app_theme.dart';
import 'package:field_visits/core/widgets/empty_state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Smoke test: the shared empty state renders with the app theme.
void main() {
  testWidgets('empty state shows title and message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: EmptyStateView(
            icon: Icons.storefront_outlined,
            title: 'No visits yet today',
            message: 'Log your first visit.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No visits yet today'), findsOneWidget);
    expect(find.text('Log your first visit.'), findsOneWidget);
  });
}
