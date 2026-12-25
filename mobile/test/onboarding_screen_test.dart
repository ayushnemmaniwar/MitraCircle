import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/data/app_store.dart';
import 'package:mitracircle/screens/onboarding_screen.dart';

void main() {
  testWidgets('requires at least three interests before completing setup',
      (tester) async {
    final store = AppStore(mockDataPreview: true);
    store.registerUser(store.currentUser.copyWith(interests: []));

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(store: store, requiredFirstTime: true),
      ),
    );

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Finish setup · Step 2 of 2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Find my circle'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Find my circle'));
    await tester.pumpAndSettle();
    expect(find.text('Find my circle'), findsOneWidget);
    await tester.tap(find.text('Find my circle'));
    await tester.pumpAndSettle();

    expect(find.text('Choose 3 to 5 interests to continue.'), findsOneWidget);
  });

  testWidgets('allows setup to finish without previous employers',
      (tester) async {
    final store = AppStore(mockDataPreview: true);

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(store: store, requiredFirstTime: true),
      ),
    );

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Find my circle'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Find my circle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find my circle'));
    await tester.pumpAndSettle();

    expect(store.currentUser.previousCompanies, isEmpty);
  });
}
