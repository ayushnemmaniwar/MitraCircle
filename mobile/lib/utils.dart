import 'models.dart';

const _personalDomains = {
  'gmail.com',
  'yahoo.com',
  'outlook.com',
  'hotmail.com',
  'icloud.com',
  'example.com',
  'proton.me',
};

({bool verified, String verifiedBy}) detectVerification(String email) {
  final parts = email.trim().toLowerCase().split('@');
  if (parts.length != 2 ||
      parts[1].isEmpty ||
      _personalDomains.contains(parts[1])) {
    return (verified: false, verifiedBy: '');
  }
  final domain = parts[1];
  if (domain.endsWith('.edu') ||
      domain.endsWith('.ac.in') ||
      domain.contains('alumni')) {
    return (verified: true, verifiedBy: 'College email');
  }
  return (verified: true, verifiedBy: 'Work email');
}

const _locationDistanceBands = {
  'Within 4 km',
  'Within 7 km',
  'Within 10 km',
};

bool isValidOptionalPincode(String value) =>
    value.isEmpty || RegExp(r'^[1-9][0-9]{5}$').hasMatch(value);

String locationBandForDistance(double distanceKm) {
  if (!distanceKm.isFinite || distanceKm < 0) return '';
  if (distanceKm <= 4) return 'Within 4 km';
  if (distanceKm <= 7) return 'Within 7 km';
  if (distanceKm <= 10) return 'Within 10 km';
  return 'Same city';
}

bool hasNearbyLocation(
  Profile profile, {
  Map<String, String> locationBands = const {},
  Map<String, int> locationOrder = const {},
}) {
  final band = locationBands[profile.id];
  return locationOrder.containsKey(profile.id) ||
      _locationDistanceBands.contains(band) ||
      band == 'Same area' ||
      band == 'Nearby' ||
      (profile.internalProximityHint > 0 &&
          profile.internalProximityHint <= 10);
}

int compareLocationPriority(
  Profile a,
  Profile b,
  Profile viewer, {
  Map<String, String> locationBands = const {},
  Map<String, int> locationOrder = const {},
}) {
  double? sortValue(Profile profile) {
    final order = locationOrder[profile.id];
    if (order != null) return order.toDouble();
    if (profile.internalProximityHint > 0 &&
        profile.internalProximityHint <= 10) {
      return profile.internalProximityHint;
    }
    return switch (locationBands[profile.id]) {
      'Within 4 km' => 4,
      'Same area' => 2,
      'Within 7 km' || 'Nearby' => 7,
      'Within 10 km' => 10,
      _ => null,
    };
  }

  final aDistance = sortValue(a);
  final bDistance = sortValue(b);
  if (aDistance != null && bDistance != null) {
    final byDistance = aDistance.compareTo(bDistance);
    if (byDistance != 0) return byDistance;
  } else if (aDistance != null) {
    return -1;
  } else if (bDistance != null) {
    return 1;
  }

  final aSamePostalArea = hasSamePostalArea(viewer, a);
  final bSamePostalArea = hasSamePostalArea(viewer, b);
  if (aSamePostalArea != bSamePostalArea) {
    return aSamePostalArea ? -1 : 1;
  }

  final aSameLocality = a.city == viewer.city &&
      a.locality.isNotEmpty &&
      a.locality == viewer.locality;
  final bSameLocality = b.city == viewer.city &&
      b.locality.isNotEmpty &&
      b.locality == viewer.locality;
  if (aSameLocality != bSameLocality) {
    return aSameLocality ? -1 : 1;
  }
  return 0;
}

bool hasSamePostalArea(Profile viewer, Profile other) {
  if (other.samePostalArea) return true;
  final viewerPincode = viewer.pincode.trim();
  return viewerPincode.isNotEmpty &&
      viewerPincode == other.pincode.trim() &&
      viewer.city.trim().toLowerCase() == other.city.trim().toLowerCase();
}

String areaProximityLabel(
  Profile user,
  Profile other, {
  Map<String, String> locationBands = const {},
}) {
  if (other.city.trim().toLowerCase() != user.city.trim().toLowerCase()) {
    return '';
  }
  final locationBand = locationBands[other.id];
  if (locationBand != null) return locationBand;
  if (hasSamePostalArea(user, other)) return 'Same postal area';
  if (other.internalProximityHint > 0) {
    return locationBandForDistance(other.internalProximityHint);
  }
  if (user.locality.isNotEmpty &&
      other.locality.isNotEmpty &&
      user.locality == other.locality) {
    return 'Same area';
  }
  return 'Same city';
}

bool isWithinDiscoveryRange(
  Profile user,
  Profile other, {
  Map<String, String> locationBands = const {},
}) {
  final band = areaProximityLabel(user, other, locationBands: locationBands);
  return switch (user.discoveryRange) {
    'Same area' => band == 'Within 4 km' ||
        band == 'Same area' ||
        band == 'Same postal area',
    'Nearby' => _locationDistanceBands.contains(band) ||
        band == 'Same area' ||
        band == 'Same postal area' ||
        band == 'Nearby',
    _ => band.isNotEmpty,
  };
}

bool canViewerSeeProfile(
    Profile viewer, Profile target, Set<String> blockedIds) {
  if (!target.visible ||
      target.id == viewer.id ||
      blockedIds.contains(target.id)) {
    return false;
  }
  return switch (target.whoCanSee) {
    WhoCanSee.everyone => true,
    WhoCanSee.sameCollege => viewer.college.isNotEmpty &&
        target.college.isNotEmpty &&
        viewer.college == target.college,
    WhoCanSee.womenOnly => viewer.gender == 'Woman',
  };
}

String displayWorkLabel(Profile target, {required bool connected}) {
  if (target.hideCompanyUntilConnected && !connected) {
    return target.profession.isNotEmpty
        ? target.profession
        : 'Hidden until connected';
  }
  if (target.company.isNotEmpty && target.profession.isNotEmpty) {
    return '${target.profession} at ${target.company}';
  }
  return target.company.isNotEmpty ? target.company : target.profession;
}

List<String> sharedDetails(Profile user, Profile other) {
  final out = <String>[];
  if (user.college.isNotEmpty && user.college == other.college) {
    out.add('Both studied at ${other.college}');
  }
  if (user.school.isNotEmpty && user.school == other.school) {
    out.add('Both went to ${other.school}');
  }
  if (user.company.isNotEmpty &&
      !other.hideCompanyUntilConnected &&
      user.company == other.company) {
    out.add('Both work at ${other.company}');
  }
  if (user.hometown.isNotEmpty && user.hometown == other.hometown) {
    out.add('Both from ${other.hometown}');
  }
  for (final lang in user.languages.where(other.languages.contains).take(2)) {
    out.add('Both speak $lang');
  }
  for (final interest
      in user.interests.where(other.interests.contains).take(2)) {
    out.add('Both enjoy ${interest.toLowerCase()}');
  }
  return out;
}

int matchingScore(Profile user, Profile other) {
  final factors = [
    user.college.isNotEmpty && user.college == other.college,
    user.school.isNotEmpty && user.school == other.school,
    user.company.isNotEmpty &&
        !other.hideCompanyUntilConnected &&
        user.company == other.company,
    user.hometown.isNotEmpty && user.hometown == other.hometown,
    user.languages.any(other.languages.contains),
    user.interests.any(other.interests.contains),
  ];
  return factors.where((f) => f).length;
}

List<Profile> filterProfiles({
  required List<Profile> profiles,
  required SearchFilters filters,
  required Profile currentUser,
  required Set<String> blockedIds,
  Map<String, String> locationBands = const {},
  Map<String, int> locationOrder = const {},
}) {
  final q = filters.query.trim().toLowerCase();
  final results = profiles.where((p) {
    if (!canViewerSeeProfile(currentUser, p, blockedIds)) return false;
    if (filters.verifiedOnly && !p.verified) return false;
    if (q.isNotEmpty) {
      final hay = [
        p.name,
        p.college,
        p.school,
        if (!p.hideCompanyUntilConnected) p.company,
        p.locality,
        p.city,
        p.hometown,
        ...p.languages,
        ...p.interests,
      ].join(' ').toLowerCase();
      if (!hay.contains(q)) return false;
    }
    if (filters.city.isNotEmpty && p.city != filters.city) return false;
    if (filters.locality.isNotEmpty && p.locality != filters.locality) {
      return false;
    }
    if (filters.areaBand.isNotEmpty) {
      if (filters.areaBand == 'Same postal area' &&
          !hasSamePostalArea(currentUser, p)) {
        return false;
      }
      final band = areaProximityLabel(
        currentUser,
        p,
        locationBands: locationBands,
      );
      if (filters.areaBand == 'Same area' &&
          band != 'Same area' &&
          band != 'Same postal area' &&
          band != 'Within 4 km') {
        return false;
      }
      if (filters.areaBand == 'Nearby' &&
          band != 'Same area' &&
          band != 'Same postal area' &&
          band != 'Nearby' &&
          !_locationDistanceBands.contains(band)) {
        return false;
      }
      if (filters.areaBand == 'Same city' && p.city != currentUser.city) {
        return false;
      }
    }
    if (filters.college.isNotEmpty && p.college != filters.college) {
      return false;
    }
    if (filters.company.isNotEmpty &&
        (p.hideCompanyUntilConnected || p.company != filters.company)) {
      return false;
    }
    if (filters.hometown.isNotEmpty && p.hometown != filters.hometown) {
      return false;
    }
    if (filters.language.isNotEmpty &&
        !p.languages.contains(filters.language)) {
      return false;
    }
    if (filters.interest.isNotEmpty &&
        !p.interests.contains(filters.interest)) {
      return false;
    }
    return true;
  }).toList();

  switch (filters.sort) {
    case SortMode.sameArea:
      results.sort((a, b) {
        final byLocation = compareLocationPriority(
          a,
          b,
          currentUser,
          locationBands: locationBands,
          locationOrder: locationOrder,
        );
        if (byLocation != 0) return byLocation;
        return matchingScore(currentUser, b)
            .compareTo(matchingScore(currentUser, a));
      });
    case SortMode.recent:
      results.sort((a, b) {
        final byLocation = compareLocationPriority(
          a,
          b,
          currentUser,
          locationBands: locationBands,
          locationOrder: locationOrder,
        );
        if (byLocation != 0) return byLocation;
        return b.joinedAt.compareTo(a.joinedAt);
      });
    case SortMode.relevance:
      results.sort((a, b) {
        final byLocation = compareLocationPriority(
          a,
          b,
          currentUser,
          locationBands: locationBands,
          locationOrder: locationOrder,
        );
        if (byLocation != 0) return byLocation;
        return matchingScore(currentUser, b)
            .compareTo(matchingScore(currentUser, a));
      });
  }
  return results;
}

int profileCompletion(Profile p) {
  final checks = [
    p.avatar.isNotEmpty,
    p.name.isNotEmpty,
    p.age != null,
    p.bio.isNotEmpty,
    p.city.isNotEmpty,
    p.locality.isNotEmpty,
    p.hometown.isNotEmpty,
    p.college.isNotEmpty,
    p.company.isNotEmpty,
    p.profession.isNotEmpty,
    p.languages.isNotEmpty,
    p.interests.isNotEmpty,
    p.verified,
  ];
  return (checks.where((c) => c).length / checks.length * 100).round();
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  return parts.take(2).map((e) => e[0].toUpperCase()).join();
}

String shortTime(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now().toLocal();
  final sameDay =
      local.year == now.year && local.month == now.month && local.day == now.day;
  if (sameDay) {
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final min = local.minute.toString().padLeft(2, '0');
    final suffix = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $suffix';
  }
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[local.month - 1]} ${local.day}';
}
