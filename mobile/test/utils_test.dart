import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/data/app_store.dart';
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

  test('Profile.toDbJson omits server-managed verification fields and preserves null age', () {
    final p = Profile(
      id: 'u-123',
      name: 'Meera',
      email: 'meera@company.com',
      age: null,
      city: 'Hyderabad',
      locality: 'Madhapur',
      languages: ['English', 'Telugu'],
      interests: ['Reading'],
      whoCanSee: WhoCanSee.womenOnly,
      hideCompanyUntilConnected: true,
      joinedAt: DateTime(2026, 12, 23),
      verified: true,
      verifiedBy: 'Work email',
    );

    final json = p.toDbJson();
    expect(json.containsKey('verified'), false);
    expect(json.containsKey('verified_by'), false);
    expect(json.containsKey('joined_at'), false);
    expect(json['age'], isNull);
    expect(json['who_can_see'], 'women_only');
    expect(json['hide_company_until_connected'], true);

    final restored = Profile.fromJson({
      ...json,
      'verified': true,
      'verified_by': 'Work email',
      'joined_at': '2026-12-23T00:00:00.000Z',
    });
    expect(restored.id, 'u-123');
    expect(restored.age, isNull);
    expect(restored.whoCanSee, WhoCanSee.womenOnly);
    expect(restored.verifiedBy, 'Work email');
  });

  test('AppStore saveProfile and completeOnboarding work cleanly in demo mode', () async {
    final store = AppStore(supabaseEnabled: false);
    expect(store.needsOnboarding, false);

    final updated = Profile(
      id: store.currentUser.id,
      name: 'Ayush Updated',
      email: store.currentUser.email,
      age: null,
      bio: 'Updated bio',
      city: 'Hyderabad',
      locality: 'Gachibowli',
      languages: ['English'],
      interests: ['Technology'],
      joinedAt: store.currentUser.joinedAt,
    );
    final saveErr = await store.saveProfile(updated);
    expect(saveErr, isNull);
    expect(store.currentUser.name, 'Ayush Updated');
    expect(store.currentUser.bio, 'Updated bio');
    expect(store.currentUser.age, isNull);
    expect(store.currentUser.locality, 'Gachibowli');

    final onboarded = updated.copyWith(name: 'Fresh User', city: 'Pune');
    final onboardErr = await store.completeOnboarding(onboarded);
    expect(onboardErr, isNull);
    expect(store.currentUser.name, 'Fresh User');
    expect(store.currentUser.city, 'Pune');
  });

  test('AppStore disconnectUser, blockUser, and unblockUser work cleanly in demo mode', () async {
    final store = AppStore(supabaseEnabled: false);
    // p3 starts connected in seedRequests()
    expect(store.isConnectedTo('p3'), true);

    final discErr = await store.disconnectUser('p3');
    expect(discErr, isNull);
    expect(store.isConnectedTo('p3'), false);
    expect(store.activeConversations.any((c) => c.participantId == 'p3'), false);

    await store.blockUser('p6');
    expect(store.blockedIds.contains('p6'), true);
    expect(store.blockedUsers.any((b) => b.id == 'p6'), true);
    expect(store.isConnectedTo('p6'), false);

    final unbErr = await store.unblockUser('p6');
    expect(unbErr, isNull);
    expect(store.blockedIds.contains('p6'), false);
    expect(store.blockedUsers.any((b) => b.id == 'p6'), false);
    // Unblocking must NOT auto-restore the previous connection
    expect(store.isConnectedTo('p6'), false);
  });

  test('shortTime converts UTC timestamps to device local time', () {
    final localNow = DateTime.now();
    final utcSameMoment = localNow.toUtc();
    final expectedHour = localNow.hour % 12 == 0 ? 12 : localNow.hour % 12;
    final expectedMin = localNow.minute.toString().padLeft(2, '0');
    final expectedSuffix = localNow.hour >= 12 ? 'PM' : 'AM';
    expect(
      shortTime(utcSameMoment),
      '$expectedHour:$expectedMin $expectedSuffix',
    );
  });

  test('profileCompletion counts avatar toward completeness score', () {
    final withoutPhoto = baseUser.copyWith(avatar: '');
    final withPhoto = baseUser.copyWith(avatar: 'https://example.com/a.jpg');
    expect(profileCompletion(withPhoto), greaterThan(profileCompletion(withoutPhoto)));
  });
}
