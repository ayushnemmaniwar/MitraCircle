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

  test(
    'detectVerification distinguishes college, work, and personal emails',
    () {
      expect(detectVerification('a@bits-pilani.ac.in').verified, true);
      expect(
        detectVerification('a@bits-pilani.ac.in').verifiedBy,
        'College email',
      );
      expect(detectVerification('a@salesforce.com').verified, true);
      expect(detectVerification('a@salesforce.com').verifiedBy, 'Work email');
      expect(detectVerification('a@gmail.com').verified, false);
    },
  );

  test('areaProximityLabel returns rounded distance bands', () {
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
    expect(areaProximityLabel(baseUser, nearby), 'Within 4 km');
    expect(areaProximityLabel(baseUser, far), 'Within 10 km');
  });

  test('pincode is optional but must use the six-digit Indian format', () {
    expect(isValidOptionalPincode(''), true);
    expect(isValidOptionalPincode('500084'), true);
    expect(isValidOptionalPincode('050084'), false);
    expect(isValidOptionalPincode('50008'), false);
    expect(isValidOptionalPincode('5000a4'), false);
  });

  test('same postal area is private and can be filtered without GPS', () {
    final viewer = baseUser.copyWith(pincode: '500084');
    final profileWithMatchingPincode = Profile(
      id: 'u4',
      name: 'Meera',
      email: 'm@co.com',
      city: 'Hyderabad',
      pincode: '500084',
      joinedAt: DateTime(2026, 1, 2),
    );
    final samePostalArea = Profile(
      id: 'u2',
      name: 'Priya',
      email: 'p@co.com',
      city: 'Hyderabad',
      locality: 'Madhapur',
      samePostalArea: true,
      joinedAt: DateTime(2026, 1, 2),
    );
    final otherArea = Profile(
      id: 'u3',
      name: 'Arjun',
      email: 'a@co.com',
      city: 'Hyderabad',
      locality: 'Madhapur',
      joinedAt: DateTime(2026, 1, 2),
    );

    expect(hasSamePostalArea(viewer, profileWithMatchingPincode), true);
    expect(hasSamePostalArea(viewer, otherArea), false);
    expect(areaProximityLabel(viewer, samePostalArea), 'Same postal area');
    expect(
      filterProfiles(
        profiles: [otherArea, samePostalArea],
        filters: const SearchFilters(areaBand: 'Same postal area'),
        currentUser: viewer,
        blockedIds: {},
      ).map((profile) => profile.id),
      ['u2'],
    );
    expect(viewer.toDbJson().containsKey('pincode'), false);
  });

  test('location distances round up to 4, 7, and 10 km bands', () {
    expect(locationBandForDistance(0), 'Within 4 km');
    expect(locationBandForDistance(4), 'Within 4 km');
    expect(locationBandForDistance(4.01), 'Within 7 km');
    expect(locationBandForDistance(7), 'Within 7 km');
    expect(locationBandForDistance(7.01), 'Within 10 km');
    expect(locationBandForDistance(10), 'Within 10 km');
    expect(locationBandForDistance(10.01), 'Same city');
    expect(locationBandForDistance(-1), '');
  });

  test('nearby includes distance matches through 10 km but not farther', () {
    final withinTen = Profile(
      id: 'u2',
      name: 'Priya',
      email: 'p@co.com',
      city: 'Hyderabad',
      locality: 'Gachibowli',
      internalProximityHint: 9.8,
      joinedAt: DateTime(2026, 1, 2),
    );
    final beyondTen = Profile(
      id: 'u3',
      name: 'Arjun',
      email: 'a@co.com',
      city: 'Hyderabad',
      locality: 'Kondapur',
      internalProximityHint: 10.1,
      joinedAt: DateTime(2026, 1, 2),
    );
    final nearbyUser = baseUser.copyWith(discoveryRange: 'Nearby');

    expect(isWithinDiscoveryRange(nearbyUser, withinTen), true);
    expect(isWithinDiscoveryRange(nearbyUser, beyondTen), false);
  });

  test(
    'location-enabled profiles sort nearest-first before locality fallback',
    () {
      final withinTwo = Profile(
        id: 'u2',
        name: 'Priya',
        email: 'p@co.com',
        city: 'Hyderabad',
        locality: 'Gachibowli',
        internalProximityHint: 1.2,
        joinedAt: DateTime(2026, 1, 2),
      );
      final withinTen = Profile(
        id: 'u3',
        name: 'Arjun',
        email: 'a@co.com',
        city: 'Hyderabad',
        locality: 'Madhapur',
        internalProximityHint: 9.8,
        joinedAt: DateTime(2026, 1, 2),
      );
      final sameLocality = Profile(
        id: 'u4',
        name: 'Meera',
        email: 'm@co.com',
        city: 'Hyderabad',
        locality: 'Kondapur',
        joinedAt: DateTime(2026, 1, 2),
      );

      final results = filterProfiles(
        profiles: [sameLocality, withinTen, withinTwo],
        filters: const SearchFilters(sort: SortMode.relevance),
        currentUser: baseUser,
        blockedIds: {},
      );

      expect(results.map((profile) => profile.id), ['u2', 'u3', 'u4']);
    },
  );

  test('server distance order sorts exact matches within the same bucket', () {
    final nearer = Profile(
      id: 'u2',
      name: 'Priya',
      email: 'p@co.com',
      city: 'Hyderabad',
      locality: 'Gachibowli',
      joinedAt: DateTime(2026, 1, 2),
    );
    final farther = Profile(
      id: 'u3',
      name: 'Arjun',
      email: 'a@co.com',
      city: 'Hyderabad',
      locality: 'Madhapur',
      joinedAt: DateTime(2026, 1, 2),
    );
    final localOnly = Profile(
      id: 'u4',
      name: 'Meera',
      email: 'm@co.com',
      city: 'Hyderabad',
      locality: 'Kondapur',
      joinedAt: DateTime(2026, 1, 2),
    );

    final results = filterProfiles(
      profiles: [farther, localOnly, nearer],
      filters: const SearchFilters(),
      currentUser: baseUser,
      blockedIds: {},
      locationBands: const {'u2': 'Within 4 km', 'u3': 'Within 4 km'},
      locationOrder: const {'u2': 1, 'u3': 2},
    );

    expect(results.map((profile) => profile.id), ['u2', 'u3', 'u4']);
  });

  test('server location bands override locality fallback in area filters', () {
    final sameLocality = Profile(
      id: 'u2',
      name: 'Priya',
      email: 'p@co.com',
      city: 'Hyderabad',
      locality: 'Kondapur',
      joinedAt: DateTime(2026, 1, 2),
    );
    const bands = {'u2': 'Within 4 km'};

    expect(
      areaProximityLabel(baseUser, sameLocality, locationBands: bands),
      'Within 4 km',
    );
    expect(
      filterProfiles(
        profiles: [sameLocality],
        filters: const SearchFilters(areaBand: 'Nearby'),
        currentUser: baseUser,
        blockedIds: {},
        locationBands: bands,
      ).map((p) => p.id).toList(),
      ['u2'],
    );
    expect(
      filterProfiles(
        profiles: [sameLocality],
        filters: const SearchFilters(areaBand: 'Same area'),
        currentUser: baseUser,
        blockedIds: {},
        locationBands: bands,
      ).map((p) => p.id).toList(),
      ['u2'],
    );
  });

  test('discovery range applies same-area, nearby, and whole-city bands', () {
    final sameArea = Profile(
      id: 'u2',
      name: 'Priya',
      email: 'p@co.com',
      city: 'Hyderabad',
      locality: 'Kondapur',
      joinedAt: DateTime(2026, 1, 2),
    );
    final nearby = Profile(
      id: 'u3',
      name: 'Arjun',
      email: 'a@co.com',
      city: 'Hyderabad',
      locality: 'Gachibowli',
      joinedAt: DateTime(2026, 1, 2),
    );
    final cityWide = Profile(
      id: 'u4',
      name: 'Meera',
      email: 'm@co.com',
      city: 'Hyderabad',
      locality: 'Banjara Hills',
      joinedAt: DateTime(2026, 1, 2),
    );
    const bands = {
      'u2': 'Same area',
      'u3': 'Within 7 km',
      'u4': 'Same city',
    };

    expect(
      isWithinDiscoveryRange(
        baseUser.copyWith(discoveryRange: 'Same area'),
        sameArea,
        locationBands: bands,
      ),
      true,
    );
    expect(
      isWithinDiscoveryRange(
        baseUser.copyWith(discoveryRange: 'Same area'),
        nearby,
        locationBands: bands,
      ),
      false,
    );
    expect(
      isWithinDiscoveryRange(
        baseUser.copyWith(discoveryRange: 'Nearby'),
        nearby,
        locationBands: bands,
      ),
      true,
    );
    expect(
      isWithinDiscoveryRange(
        baseUser.copyWith(discoveryRange: 'Same area'),
        nearby,
        locationBands: const {'u3': 'Within 4 km'},
      ),
      true,
    );
    expect(
      isWithinDiscoveryRange(
        baseUser.copyWith(discoveryRange: 'Whole city'),
        cityWide,
        locationBands: bands,
      ),
      true,
    );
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

  test(
    'AppStore saveProfile and completeOnboarding work cleanly in demo mode',
    () async {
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
    },
  );

  test('AppStore disconnectUser, blockUser, and unblockUser work cleanly in demo mode', () async {
    final store = AppStore(supabaseEnabled: false);
    // p3 starts connected in seedRequests()
    expect(store.isConnectedTo('p3'), true);

    final discErr = await store.disconnectUser('p3');
    expect(discErr, isNull);
    expect(store.isConnectedTo('p3'), false);
    expect(
      store.activeConversations.any((c) => c.participantId == 'p3'),
      false,
    );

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
    expect(
      profileCompletion(withPhoto),
      greaterThan(profileCompletion(withoutPhoto)),
    );
  });

  test('mock preview exposes seeded profiles without signing in', () {
    final store = AppStore(supabaseEnabled: false, mockDataPreview: true);
    expect(store.isMockDataPreview, true);
    expect(store.isSignedIn, false);
    expect(store.hasLoadedProfile, true);
    expect(store.needsOnboarding, false);
    expect(store.visibleUsers.length, greaterThan(1));
    store.dispose();
  });
}
