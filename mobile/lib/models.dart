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
  final String hometown;
  final String discoveryRange; // 'Same area' | 'Nearby' | 'Whole city'
  final String school;
  final String college;
  final String graduationYear;
  final String company;
  final String previousCompany;
  final String profession;
  final List<String> languages;
  final List<String> interests;
  final String avatar;
  final DateTime joinedAt;
  final double internalProximityHint; // Internal only — never shown as km in UI
  final bool visible;
  final bool verified;
  final String verifiedBy; // 'College email' | 'Work email' | ''
  final WhoCanSee whoCanSee;
  final bool hideCompanyUntilConnected;

  const Profile({
    required this.id,
    required this.name,
    required this.email,
    this.age,
    this.gender = '',
    this.bio = '',
    required this.city,
    this.locality = '',
    this.hometown = '',
    this.discoveryRange = 'Nearby',
    this.school = '',
    this.college = '',
    this.graduationYear = '',
    this.company = '',
    this.previousCompany = '',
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
  });

  Profile copyWith({
    String? name,
    String? email,
    int? age,
    String? gender,
    String? bio,
    String? city,
    String? locality,
    String? hometown,
    String? discoveryRange,
    String? school,
    String? college,
    String? graduationYear,
    String? company,
    String? previousCompany,
    String? profession,
    List<String>? languages,
    List<String>? interests,
    String? avatar,
    bool? visible,
    bool? verified,
    String? verifiedBy,
    WhoCanSee? whoCanSee,
    bool? hideCompanyUntilConnected,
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
      hometown: hometown ?? this.hometown,
      discoveryRange: discoveryRange ?? this.discoveryRange,
      school: school ?? this.school,
      college: college ?? this.college,
      graduationYear: graduationYear ?? this.graduationYear,
      company: company ?? this.company,
      previousCompany: previousCompany ?? this.previousCompany,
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
    );
  }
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

class SearchFilters {
  final String query;
  final String city;
  final String locality;
  final String areaBand; // '' | 'Same area' | 'Nearby' | 'Same city'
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
