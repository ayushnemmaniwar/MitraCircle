import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/widgets/multi_select_chip_input.dart';

void main() {
  testWidgets('adds trimmed custom values and rejects duplicates',
      (tester) async {
    var selected = <String>{'English'};

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: MultiSelectChipInput(
              title: 'Languages',
              addLabel: 'Add a language',
              selectionHint: 'Select at least 1',
              options: const ['English'],
              selectedValues: selected,
              minSelections: 1,
              onChanged: (values) => setState(() => selected = values),
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '  Korean  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, {'English', 'Korean'});

    final customChip = find.widgetWithText(InputChip, 'Korean');
    expect(tester.widget<InputChip>(customChip).selected, isTrue);
    await tester.tap(find.text('Korean'));
    await tester.pump();
    expect(selected, {'English', 'Korean'});

    await tester.enterText(find.byType(TextField), ' korean ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, {'English', 'Korean'});
    expect(find.text('Already selected.'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: customChip,
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pump();
    expect(selected, {'English'});
  });

  testWidgets('enforces the maximum for custom interest values',
      (tester) async {
    var selected = <String>{'Cricket', 'Travel', 'Reading', 'Music'};

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: MultiSelectChipInput(
              title: 'Interests',
              addLabel: 'Add an interest',
              selectionHint: 'Choose 3–5',
              options: const ['Cricket', 'Travel', 'Reading', 'Music'],
              selectedValues: selected,
              minSelections: 3,
              maxSelections: 5,
              onChanged: (values) => setState(() => selected = values),
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Cycling');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, contains('Cycling'));

    await tester.enterText(find.byType(TextField), 'Hiking');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, isNot(contains('Hiking')));
    expect(find.text('You can select up to 5 items.'), findsOneWidget);
  });

  testWidgets('allows interests below the minimum while editing selection',
      (tester) async {
    var selected = <String>{'Cricket', 'Travel', 'Reading'};

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: MultiSelectChipInput(
              title: 'Interests',
              addLabel: 'Add an interest',
              selectionHint: 'Choose 3–5',
              options: const ['Cricket', 'Travel', 'Reading'],
              selectedValues: selected,
              minSelections: 3,
              maxSelections: 5,
              onChanged: (values) => setState(() => selected = values),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilterChip, 'Cricket'));
    await tester.pump();

    expect(selected, {'Travel', 'Reading'});
  });
}
