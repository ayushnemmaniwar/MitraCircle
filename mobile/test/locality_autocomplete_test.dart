import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/widgets/locality_autocomplete.dart';

void main() {
  testWidgets('finds Madhapur and Financial District from partial searches',
      (tester) async {
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocalityAutocomplete(
            initialValue: '',
            label: 'General area',
            onChanged: (_) {},
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    final field = find.byType(TextField);
    await tester.enterText(field, 'madhapur');
    await tester.pumpAndSettle();
    expect(find.text('Madhapur'), findsOneWidget);

    await tester.enterText(field, 'f');
    await tester.pumpAndSettle();
    expect(find.text('Financial District'), findsOneWidget);

    await tester.tap(find.text('Financial District'));
    await tester.pumpAndSettle();
    expect(selected, 'Financial District');
  });
}
