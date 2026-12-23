import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/models.dart';
import 'package:mitracircle/utils.dart';

void main() {
  final baseUser = Profile(
    id: 'u1',
    name: 'Ayush',
    email: 'ayush@salesforce.com',
    gender: 'Man',
    city: 'Hyderabad',
    locality: 'Kondapur',
    hometown: 'Nagpur',
    college: 'VNR VJIET',
    company: 'Salesforce',
    languages: ['English', 'Hindi'],
    interests: ['Reading'],
    joinedAt: DateTime(2026, 1, 1),
    verified: true,
    verifiedBy: 'Work email',
  );

  test('detectVerification distinguishes college, work, and personal emails', () {
    expect(detectVerification('a@bits-pilani.ac.in').verified, true);
    expect(detectVerification('a@bits-pilani.ac.in').verifiedBy, 'College email');
    expect(detectVerification('a@salesforce.com').verified, true);
    expect(detectVerification('a@salesforce.com').verifiedBy, 'Work email');
    expect(detectVerification('a@gmail.com').verified, false);
  });

  test('areaProximityLabel returns plain area bands, never decimal km', () {
    final sameArea = baseUser.copyWith(name: 'Rahul');
    final nearby = Profile(
      id: 'u2',
      name: 'Priya',
      email: 'p@co.com',
      city: 'Hyderabad',
      locality: 'Gachibowli',
      internalProximityHint: 3.4,
      joinedAt: DateTime(2026, 1, 2),
    );
    final far = Profile(
      id: 'u3',
      name: 'Siddharth',
      email: 's@co.com',
      city: 'Hyderabad',
      locality: 'Banjara Hills',
      internalProximityHint: 9.2,
      joinedAt: DateTime(2026, 1, 2),
    );

    expect(areaProximityLabel(baseUser, sameArea), 'Same area');
    expect(areaProximityLabel(baseUser, nearby), 'Nearby');
    expect(areaProximityLabel(baseUser, far), 'Same city');
  });

  test('canViewerSeeProfile enforces blocks, womenOnly, and sameCollege', () {
    final womanOnly = Profile(
      id: 'w1',
      name: 'Ananya',
      email: 'a@bits.ac.in',
      gender: 'Woman',
      city: 'Hyderabad',
      whoCanSee: WhoCanSee.womenOnly,
      joinedAt: DateTime(2026, 1, 1),
    );
    final sameCollege = Profile(
      id: 'c1',
      name: 'Vikram',
      email: 'v@vnr.ac.in',
      city: 'Hyderabad',
      college: 'VNR VJIET',
      whoCanSee: WhoCanSee.sameCollege,
      joinedAt: DateTime(2026, 1, 1),
    );

    expect(canViewerSeeProfile(baseUser, womanOnly, {}), false);
    expect(
      canViewerSeeProfile(baseUser.copyWith(gender: 'Woman'), womanOnly, {}),
      true,
    );
    expect(canViewerSeeProfile(baseUser, sameCollege, {}), true);
    expect(canViewerSeeProfile(baseUser, sameCollege, {'c1'}), false);
  });

  test('requestsSentToday counts non-cancelled requests from today', () {
    final now = DateTime(2026, 12, 23, 12, 0);
    final reqs = [
      ConnectionRequest(
        id: '1', fromId: 'u1', toId: 'u2', status: RequestStatus.pending,
        createdAt: DateTime(2026, 12, 23, 9, 0), note: 'Hi from Kondapur!',
      ),
      ConnectionRequest(
        id: '2', fromId: 'u1', toId: 'u3', status: RequestStatus.cancelled,
        createdAt: DateTime(2026, 12, 23, 10, 0), note: 'Hi there!',
      ),
      ConnectionRequest(
        id: '3', fromId: 'u1', toId: 'u4', status: RequestStatus.pending,
        createdAt: DateTime(2026, 12, 22, 18, 0), note: 'Yesterday note',
      ),
    ];
    expect(requestsSentToday(reqs, 'u1', now: now), 1);
  });

  test('displayWorkLabel hides company until connected when requested', () {
    final target = Profile(
      id: 'p2',
      name: 'Ananya',
      email: 'a@bits.ac.in',
      city: 'Hyderabad',
      company: 'Microsoft',
      profession: 'Product Designer',
      hideCompanyUntilConnected: true,
      joinedAt: DateTime(2026, 1, 1),
    );
    expect(displayWorkLabel(target, connected: false), 'Product Designer');
    expect(
      displayWorkLabel(target, connected: true),
      'Product Designer at Microsoft',
    );
  });
}
