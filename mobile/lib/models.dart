enum WhoCanSee { everyone, sameCollege, womenOnly }

extension WhoCanSeeX on WhoCanSee {
  String get label => switch (this) {
        WhoCanSee.everyone => 'Everyone in my city',
        WhoCanSee.sameCollege => 'Same college only',
        WhoCanSee.womenOnly => 'Women only',
      };

  String get dbValue => switch (this) {
        WhoCanSee.everyone => 'everyone',
        WhoCanSee.sameCollege => 'same_college',
        WhoCanSee.womenOnly => 'women_only',
      };

  static WhoCanSee fromDb(String? value) => switch (value) {
        'same_college' => WhoCanSee.sameCollege,
        'women_only' => WhoCanSee.womenOnly,
        _ => WhoCanSee.everyone,
      };
}

enum RequestStatus { pending, accepted, rejected, cancelled }

enum SortMode { relevance, sameArea, recent }

class Profile {
  final String id;
  final String name;
  final String email;
  final int? age;
  final String gender;
  final String bio;
  final String city;
  final String locality;
  final String pincode; // Stored and loaded via private RPCs, not profile rows.
  final String hometown;
  final String discoveryRange; // 'Same area' | 'Nearby' | 'Whole city'
  final String school;
  final String college;
  final String graduationYear;
  final String company;
  final List<String> previousCompanies;
  final String profession;
  final List<String> languages;
  final List<String> interests;
  final String avatar;
  final DateTime joinedAt;
  final double internalProximityHint; // Demo-only distance; never serialized.
  final bool visible;
  final bool verified;
  final String verifiedBy; // 'College email' | 'Work email' | ''
  final WhoCanSee whoCanSee;
  final bool hideCompanyUntilConnected;
  final bool samePostalArea; // Viewer-specific server matching result.

  const Profile({
    required this.id,
    required this.name,
    required this.email,
    this.age,
    this.gender = '',
    this.bio = '',
    required this.city,
    this.locality = '',
    this.pincode = '',
    this.hometown = '',
    this.discoveryRange = 'Nearby',
    this.school = '',
    this.college = '',
    this.graduationYear = '',
    this.company = '',
    this.previousCompanies = const [],
    this.profession = '',
    this.languages = const [],
    this.interests = const [],
    this.avatar = '',
    required this.joinedAt,
    this.internalProximityHint = 0,
    this.visible = true,
    this.verified = false,
    this.verifiedBy = '',
    this.whoCanSee = WhoCanSee.everyone,
    this.hideCompanyUntilConnected = false,
    this.samePostalArea = false,
  });

  Profile copyWith({
    String? name,
    String? email,
    int? age,
    String? gender,
    String? bio,
    String? city,
    String? locality,
    String? pincode,
    String? hometown,
    String? discoveryRange,
    String? school,
    String? college,
    String? graduationYear,
    String? company,
    List<String>? previousCompanies,
    String? profession,
    List<String>? languages,
    List<String>? interests,
    String? avatar,
    bool? visible,
    bool? verified,
    String? verifiedBy,
    WhoCanSee? whoCanSee,
    bool? hideCompanyUntilConnected,
    bool? samePostalArea,
  }) {
    return Profile(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      locality: locality ?? this.locality,
      pincode: pincode ?? this.pincode,
      hometown: hometown ?? this.hometown,
      discoveryRange: discoveryRange ?? this.discoveryRange,
      school: school ?? this.school,
      college: college ?? this.college,
      graduationYear: graduationYear ?? this.graduationYear,
      company: company ?? this.company,
      previousCompanies: previousCompanies ?? this.previousCompanies,
      profession: profession ?? this.profession,
      languages: languages ?? this.languages,
      interests: interests ?? this.interests,
      avatar: avatar ?? this.avatar,
      joinedAt: joinedAt,
      internalProximityHint: internalProximityHint,
      visible: visible ?? this.visible,
      verified: verified ?? this.verified,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      whoCanSee: whoCanSee ?? this.whoCanSee,
      hideCompanyUntilConnected:
          hideCompanyUntilConnected ?? this.hideCompanyUntilConnected,
      samePostalArea: samePostalArea ?? this.samePostalArea,
    );
  }

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        age: json['age'] as int?,
        gender: (json['gender'] as String?) ?? '',
        bio: (json['bio'] as String?) ?? '',
        city: (json['city'] as String?) ?? '',
        locality: (json['locality'] as String?) ?? '',
        hometown: (json['hometown'] as String?) ?? '',
        discoveryRange: (json['discovery_range'] as String?) ?? 'Nearby',
        school: (json['school'] as String?) ?? '',
        college: (json['college'] as String?) ?? '',
        graduationYear: (json['graduation_year'] as String?) ?? '',
        company: (json['company'] as String?) ?? '',
        previousCompanies: json['previous_companies'] is List
            ? (json['previous_companies'] as List)
                .map((e) => e.toString())
                .toList()
            : switch (json['previous_company']) {
                String value when value.trim().isNotEmpty => [value.trim()],
                _ => const [],
              },
        profession: (json['profession'] as String?) ?? '',
        languages: ((json['languages'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        interests: ((json['interests'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        avatar: (json['avatar_url'] as String?) ?? '',
        joinedAt: json['joined_at'] != null
            ? DateTime.parse(json['joined_at'] as String).toLocal()
            : DateTime.now(),
        visible: (json['visible'] as bool?) ?? true,
        verified: (json['verified'] as bool?) ?? false,
        verifiedBy: (json['verified_by'] as String?) ?? '',
        whoCanSee: WhoCanSeeX.fromDb(json['who_can_see'] as String?),
        hideCompanyUntilConnected:
            (json['hide_company_until_connected'] as bool?) ?? false,
      );

  Map<String, dynamic> toDbJson() => {
        'id': id,
        'name': name,
        'email': email,
        'age': age,
        'gender': gender,
        'bio': bio,
        'city': city,
        'locality': locality,
        'hometown': hometown,
        'school': school,
        'college': college,
        'graduation_year': graduationYear,
        'company': company,
        'previous_companies': previousCompanies,
        'previous_company': previousCompanies.isNotEmpty
            ? previousCompanies.first
            : '',
        'profession': profession,
        'languages': languages,
        'interests': interests,
        'avatar_url': avatar,
        'visible': visible,
        'who_can_see': whoCanSee.dbValue,
        'hide_company_until_connected': hideCompanyUntilConnected,
        'discovery_range': discoveryRange,
      };
}

class ConnectionRequest {
  final String id;
  final String fromId;
  final String toId;
  final RequestStatus status;
  final DateTime createdAt;
  final String note;

  const ConnectionRequest({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.status,
    required this.createdAt,
    this.note = '',
  });

  ConnectionRequest copyWith({RequestStatus? status}) => ConnectionRequest(
        id: id,
        fromId: fromId,
        toId: toId,
        status: status ?? this.status,
        createdAt: createdAt,
        note: note,
      );
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });
}

class Conversation {
  final String id;
  final String participantId;
  final List<ChatMessage> messages;

  const Conversation({
    required this.id,
    required this.participantId,
    required this.messages,
  });

  Conversation copyWith({List<ChatMessage>? messages}) => Conversation(
        id: id,
        participantId: participantId,
        messages: messages ?? this.messages,
      );
}

class BlockedUser {
  final String id;
  final String name;
  final String avatar;
  final DateTime blockedAt;

  const BlockedUser({
    required this.id,
    required this.name,
    this.avatar = '',
    required this.blockedAt,
  });

  factory BlockedUser.fromJson(Map<String, dynamic> json) => BlockedUser(
        id: json['blocked_id'].toString(),
        name: (json['name'] as String?) ?? 'User',
        avatar: (json['avatar_url'] as String?) ?? '',
        blockedAt: json['blocked_at'] != null
            ? DateTime.parse(json['blocked_at'] as String).toLocal()
            : DateTime.now(),
      );
}

class SearchFilters {
  final String query;
  final String city;
  final String locality;
  final String areaBand;
  final String college;
  final String company;
  final String hometown;
  final String language;
  final String interest;
  final bool verifiedOnly;
  final SortMode sort;

  const SearchFilters({
    this.query = '',
    this.city = '',
    this.locality = '',
    this.areaBand = '',
    this.college = '',
    this.company = '',
    this.hometown = '',
    this.language = '',
    this.interest = '',
    this.verifiedOnly = false,
    this.sort = SortMode.relevance,
  });

  SearchFilters copyWith({
    String? query,
    String? city,
    String? locality,
    String? areaBand,
    String? college,
    String? company,
    String? hometown,
    String? language,
    String? interest,
    bool? verifiedOnly,
    SortMode? sort,
  }) =>
      SearchFilters(
        query: query ?? this.query,
        city: city ?? this.city,
        locality: locality ?? this.locality,
        areaBand: areaBand ?? this.areaBand,
        college: college ?? this.college,
        company: company ?? this.company,
        hometown: hometown ?? this.hometown,
        language: language ?? this.language,
        interest: interest ?? this.interest,
        verifiedOnly: verifiedOnly ?? this.verifiedOnly,
        sort: sort ?? this.sort,
      );

  bool get hasAnyFilter =>
      query.trim().isNotEmpty ||
      city.isNotEmpty ||
      locality.isNotEmpty ||
      areaBand.isNotEmpty ||
      college.isNotEmpty ||
      company.isNotEmpty ||
      hometown.isNotEmpty ||
      language.isNotEmpty ||
      interest.isNotEmpty ||
      verifiedOnly;
}
