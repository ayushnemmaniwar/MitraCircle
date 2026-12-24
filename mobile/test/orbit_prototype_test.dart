import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/data/app_store.dart';
import 'package:mitracircle/models.dart';
import 'package:mitracircle/screens/orbit_prototype_screen.dart';

void main() {
  final viewer = Profile(
    id: 'me',
    name: 'Anurag Pola',
    email: 'anurag@college.edu',
    city: 'Hyderabad',
    locality: 'Kondapur',
    hometown: 'Nagpur',
    college: 'VNR VJIET',
    company: 'Salesforce',
    languages: ['Telugu', 'English'],
    interests: ['Table tennis', 'Reading'],
    joinedAt: DateTime(2026, 1, 1),
    verified: true,
  );

  group('computeOrbitMatch', () {
    test('places strong roots overlap on inner ring', () {
      final peer = Profile(
        id: 'p1',
        name: 'Rahul Sharma',
        email: 'r@salesforce.com',
        city: 'Hyderabad',
        locality: 'Kondapur',
        hometown: 'Nagpur',
        college: 'VNR VJIET',
        company: 'Salesforce',
        languages: ['Telugu'],
        interests: ['Reading'],
        joinedAt: DateTime(2026, 2, 1),
      );

      final match = computeOrbitMatch(viewer, peer);
      expect(match.ring, OrbitRing.inner);
      expect(match.overlaps.map((o) => o.category), contains('SAME COLLEGE'));
      expect(match.overlaps.map((o) => o.category), contains('SAME HOMETOWN'));
      expect(match.overlaps.map((o) => o.category), contains('SAME COMPANY'));
      expect(match.overlaps.map((o) => o.category), contains('SAME AREA'));
    });

    test('respects hideCompanyUntilConnected privacy flag', () {
      final peer = Profile(
        id: 'p2',
        name: 'Ananya Reddy',
        email: 'a@corp.com',
        city: 'Hyderabad',
        locality: 'Gachibowli',
        company: 'Salesforce',
        hideCompanyUntilConnected: true,
        languages: ['English'],
        interests: ['Music'],
        joinedAt: DateTime(2026, 2, 1),
      );

      final match = computeOrbitMatch(viewer, peer);
      expect(
        match.overlaps.map((o) => o.category),
        isNot(contains('SAME COMPANY')),
      );
      expect(match.ring, OrbitRing.outer);
    });

    test('handles zero overlap as outer ring wildcard', () {
      final peer = Profile(
        id: 'p3',
        name: 'Manish Bhat',
        email: 'm@other.com',
        city: 'Bengaluru',
        locality: 'Koramangala',
        hometown: 'Mysuru',
        college: 'RVCE',
        company: 'OtherCo',
        languages: ['Kannada'],
        interests: ['Football'],
        joinedAt: DateTime(2026, 2, 1),
      );

      final match = computeOrbitMatch(viewer, peer);
      expect(match.ring, OrbitRing.outer);
      expect(match.overlaps, isEmpty);
      expect(match.score, 0);
    });
  });

  group('OrbitPrototypeScreen widget smoke tests', () {
    testWidgets('opens receipt overlay on shake button tap and closes cleanly',
        (tester) async {
      final store = AppStore(supabaseEnabled: false, mockDataPreview: true);
      await tester.pumpWidget(
        MaterialApp(
          home: OrbitPrototypeScreen(
            store: store,
            onOpenChat: (_) {},
            enableShakeSensor: false,
          ),
        ),
      );
      await tester.pump(Duration(milliseconds: 200));

      expect(find.text('Orbit'), findsOneWidget);
      expect(find.text('Shake for 1 match'), findsOneWidget);

      await tester.tap(find.text('Shake for 1 match'));
      await tester.pump(Duration(milliseconds: 700));

      expect(find.text('MITRACIRCLE'), findsOneWidget);
      expect(find.text('OVERLAP SCORE'), findsOneWidget);
      expect(find.text('Print another'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pump(Duration(milliseconds: 700));

      expect(find.text('MITRACIRCLE'), findsNothing);
    });

    testWidgets('tapping a peer bubble opens the live Venn diagram overlay',
        (tester) async {
      final store = AppStore(supabaseEnabled: false, mockDataPreview: true);
      await tester.pumpWidget(
        MaterialApp(
          home: OrbitPrototypeScreen(
            store: store,
            onOpenChat: (_) {},
            enableShakeSensor: false,
          ),
        ),
      );
      await tester.pump(Duration(milliseconds: 200));

      // Rahul is in seedProfiles().
      final rahulLabel = find.text('Rahul');
      expect(rahulLabel, findsOneWidget);
      await tester.tap(rahulLabel);
      await tester.pump(Duration(milliseconds: 600));

      expect(find.text('Back to orbit'), findsOneWidget);
      expect(find.textContaining('Rahul Sharma'), findsOneWidget);
    });
  });
}
