import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/data/app_store.dart';
import 'package:mitracircle/screens/discover_screen.dart';

void main() {
  testWidgets(
    'Discover shows profiles outside the location range without km labels',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final store = AppStore(mockDataPreview: true);
      addTearDown(store.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: DiscoverScreen(
            store: store,
            onOpenSearch: () {},
            onOpenChat: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dev Malhotra, 28'), findsOneWidget);
      expect(find.textContaining('Within '), findsNothing);
    },
  );
}
