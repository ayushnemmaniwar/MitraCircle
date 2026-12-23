import '../models.dart';

const languageOptions = [
  'English', 'Hindi', 'Telugu', 'Tamil', 'Kannada',
  'Malayalam', 'Marathi', 'Bengali', 'Urdu', 'Gujarati',
];

const interestOptions = [
  'Cricket', 'Football', 'Badminton', 'Table tennis', 'Travel',
  'Reading', 'Movies', 'Music', 'Technology', 'Photography',
  'Fitness', 'Food', 'Entrepreneurship',
];

const localityOptions = [
  'Kondapur', 'Madhapur', 'Gachibowli', 'Kukatpally', 'Miyapur',
  'Banjara Hills', 'Hitech City', 'Jubilee Hills', 'Manikonda',
];

final Profile seedCurrentUser = Profile(
  id: 'me',
  name: 'Ayush Nemmaniwar',
  email: 'ayush@salesforce.com',
  age: 25,
  gender: 'Prefer not to say',
  bio: 'Building meaningful things at work and finding my people in Hyderabad. Always up for a good rally or a book recommendation.',
  city: 'Hyderabad',
  locality: 'Kondapur',
  hometown: 'Nagpur',
  school: 'St. Paul High School',
  college: 'VNR VJIET',
  graduationYear: '2022',
  company: 'Salesforce',
  profession: 'Software Engineer',
  languages: ['English', 'Hindi', 'Telugu'],
  interests: ['Table tennis', 'Technology', 'Reading'],
  avatar: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=400&h=400&q=80',
  joinedAt: DateTime(2025, 9, 1),
  verified: true,
  verifiedBy: 'Work email',
);

List<Profile> seedProfiles() {
  final raw = [
    Profile(
      id: 'p1', name: 'Rahul Sharma', email: 'rahul@salesforce.com', age: 26, gender: 'Man',
      bio: 'Weekend badminton player, weekday product person. Always looking for a good chai spot in Kondapur.',
      city: 'Hyderabad', locality: 'Kondapur', hometown: 'Nagpur',
      school: 'Delhi Public School', college: 'VNR VJIET', graduationYear: '2021',
      company: 'Salesforce', previousCompany: 'TCS', profession: 'Product Manager',
      languages: ['Telugu', 'English', 'Hindi'], interests: ['Badminton', 'Travel', 'Technology'],
      avatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 10, 3), internalProximityHint: 2.1, verified: true, verifiedBy: 'Work email',
    ),
    Profile(
      id: 'p2', name: 'Ananya Reddy', email: 'ananya@bits-pilani.ac.in', age: 24, gender: 'Woman',
      bio: 'Designer by day, amateur photographer by golden hour. Here to make this city feel a little smaller.',
      city: 'Hyderabad', locality: 'Gachibowli', hometown: 'Vijayawada',
      school: 'Narayana School', college: 'BITS Pilani', graduationYear: '2023',
      company: 'Microsoft', profession: 'Product Designer',
      languages: ['Telugu', 'English'], interests: ['Photography', 'Travel', 'Music'],
      avatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 11, 10), internalProximityHint: 4.8, verified: true, verifiedBy: 'College email',
      hideCompanyUntilConnected: true,
    ),
    Profile(
      id: 'p3', name: 'Arjun Mehta', email: 'arjun@google.com', age: 25, gender: 'Man',
      bio: 'Recently moved from Pune. Amateur guitarist and serious fan of filter coffee.',
      city: 'Hyderabad', locality: 'Kondapur', hometown: 'Pune',
      school: 'DAV Public School', college: 'VNR VJIET', graduationYear: '2022',
      company: 'Google', profession: 'Data Analyst',
      languages: ['English', 'Hindi', 'Marathi'], interests: ['Music', 'Technology', 'Cricket'],
      avatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 12, 2), internalProximityHint: 1.4, verified: true, verifiedBy: 'Work email',
    ),
    Profile(
      id: 'p4', name: 'Priya Nair', email: 'priya@salesforce.com', age: 27, gender: 'Woman',
      bio: 'People person, travel planner, and home cook. Looking for a badminton doubles partner.',
      city: 'Hyderabad', locality: 'Hitech City', hometown: 'Kochi',
      school: 'Kendriya Vidyalaya', college: 'NIT Calicut', graduationYear: '2021',
      company: 'Salesforce', profession: 'Marketing Manager',
      languages: ['Malayalam', 'English', 'Hindi'], interests: ['Badminton', 'Food', 'Travel'],
      avatar: 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 8, 13), internalProximityHint: 3.3, verified: true, verifiedBy: 'Work email',
    ),
    Profile(
      id: 'p5', name: 'Vikram Raju', email: 'vikram@amazon.com', age: 29, gender: 'Man',
      bio: 'Startup builder who believes every problem is better solved after a game of table tennis.',
      city: 'Hyderabad', locality: 'Manikonda', hometown: 'Warangal',
      school: 'St. Peters High School', college: 'VNR VJIET', graduationYear: '2019',
      company: 'Amazon', previousCompany: 'Salesforce', profession: 'Engineering Manager',
      languages: ['Telugu', 'English', 'Hindi'], interests: ['Table tennis', 'Entrepreneurship', 'Cricket'],
      avatar: 'https://images.unsplash.com/photo-1504593811423-6dd665756598?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 11, 16), internalProximityHint: 8.2, verified: true, verifiedBy: 'Work email',
    ),
    Profile(
      id: 'p6', name: 'Sneha Kulkarni', email: 'sneha@deloitte.com', age: 26, gender: 'Woman',
      bio: 'Reading three books at once and finishing none. Let’s fix that over coffee.',
      city: 'Hyderabad', locality: 'Jubilee Hills', hometown: 'Mumbai',
      school: 'St. Josephs Convent', college: 'Pune University', graduationYear: '2021',
      company: 'Deloitte', profession: 'Consultant',
      languages: ['Marathi', 'Hindi', 'English'], interests: ['Reading', 'Movies', 'Food'],
      avatar: 'https://images.unsplash.com/photo-1531123897727-8f129e1688ce?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 7, 24), internalProximityHint: 7.8, verified: true, verifiedBy: 'Work email',
    ),
    Profile(
      id: 'p7', name: 'Farah Khan', email: 'farah@gmail.com', age: 24, gender: 'Woman',
      bio: 'Living for good conversations and new recipes. Hyderabad has the best food — prove me wrong.',
      city: 'Hyderabad', locality: 'Madhapur', hometown: 'Lucknow',
      school: 'City Montessori School', college: 'Osmania University', graduationYear: '2023',
      company: 'Microsoft', profession: 'UX Researcher',
      languages: ['Hindi', 'English', 'Urdu'], interests: ['Food', 'Reading', 'Travel'],
      avatar: 'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 11, 27), internalProximityHint: 4.4, verified: false, verifiedBy: '',
    ),
    Profile(
      id: 'p8', name: 'Tarun Goud', email: 'tarun@vnrvjiet.in', age: 24, gender: 'Man',
      bio: 'If there’s a table tennis table, I’m in. Also learning photography and city walks.',
      city: 'Hyderabad', locality: 'Kukatpally', hometown: 'Nizamabad',
      school: 'Narayana School', college: 'VNR VJIET', graduationYear: '2023',
      company: 'TCS', profession: 'Software Developer',
      languages: ['Telugu', 'English'], interests: ['Table tennis', 'Photography', 'Cricket'],
      avatar: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 11, 19), internalProximityHint: 6.4, verified: true, verifiedBy: 'College email',
    ),
    Profile(
      id: 'p9', name: 'Dev Malhotra', email: 'dev@freshworks.com', age: 28, gender: 'Man',
      bio: 'Pune-based founder exploring what comes after the workday.',
      city: 'Pune', locality: 'Baner', hometown: 'Delhi',
      school: 'Modern School', college: 'VNR VJIET', graduationYear: '2020',
      company: 'Freshworks', profession: 'Founder',
      languages: ['Hindi', 'English', 'Telugu'], interests: ['Entrepreneurship', 'Cricket', 'Technology'],
      avatar: 'https://images.unsplash.com/photo-1508214751196-bcfd4ca60f91?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 7, 12), verified: true, verifiedBy: 'Work email',
    ),
    Profile(
      id: 'p10', name: 'Manish Bhat', email: 'manish@microsoft.com', age: 29, gender: 'Man',
      bio: 'Bengaluru backend engineer. Big on football, coffee, and road trips.',
      city: 'Bengaluru', locality: 'Koramangala', hometown: 'Mysuru',
      school: 'Mysore Public School', college: 'RV College of Engineering', graduationYear: '2019',
      company: 'Microsoft', profession: 'Software Engineer',
      languages: ['Kannada', 'English', 'Hindi'], interests: ['Football', 'Travel', 'Technology'],
      avatar: 'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=400&h=400&q=80',
      joinedAt: DateTime(2026, 6, 30), verified: true, verifiedBy: 'Work email',
    ),
  ];
  return [seedCurrentUser, ...raw];
}

List<ConnectionRequest> seedRequests() {
  final now = DateTime.now();
  return [
    ConnectionRequest(
      id: 'r1', fromId: 'p1', toId: 'me', status: RequestStatus.pending,
      createdAt: now.subtract(Duration(days: 1)),
      note: 'Hey Ayush! Also from Nagpur & VNR — up for badminton or chai around Kondapur?',
    ),
    ConnectionRequest(
      id: 'r2', fromId: 'p4', toId: 'me', status: RequestStatus.pending,
      createdAt: now.subtract(Duration(days: 3)),
      note: 'Hi! Saw we both work at Salesforce in Hyderabad. Would love to connect!',
    ),
    ConnectionRequest(
      id: 'r3', fromId: 'p5', toId: 'me', status: RequestStatus.pending,
      createdAt: now.subtract(Duration(days: 2)),
      note: 'Hello from a VNR 2019 senior! Happy to swap table tennis and city tips.',
    ),
    ConnectionRequest(
      id: 'r4', fromId: 'me', toId: 'p3', status: RequestStatus.accepted,
      createdAt: now.subtract(Duration(days: 8)),
      note: 'Hey Arjun! Small world seeing another VNR 2022 grad in Kondapur.',
    ),
    ConnectionRequest(
      id: 'r5', fromId: 'p6', toId: 'me', status: RequestStatus.accepted,
      createdAt: now.subtract(Duration(days: 12)),
      note: 'Hi Ayush! Always looking for good book recs in Hyderabad.',
    ),
  ];
}

List<Conversation> seedConversations() {
  final now = DateTime.now();
  return [
    Conversation(
      id: 'c-p3',
      participantId: 'p3',
      messages: [
        ChatMessage(id: 'm1', senderId: 'p3', text: 'Hey Ayush! Saw we both went to VNR. Small world!', sentAt: now.subtract(Duration(minutes: 90))),
        ChatMessage(id: 'm2', senderId: 'me', text: 'It really is! What batch were you?', sentAt: now.subtract(Duration(minutes: 85))),
        ChatMessage(id: 'm3', senderId: 'p3', text: '2022. We should grab coffee sometime in Kondapur!', sentAt: now.subtract(Duration(minutes: 80))),
      ],
    ),
    Conversation(
      id: 'c-p6',
      participantId: 'p6',
      messages: [
        ChatMessage(id: 'm4', senderId: 'me', text: 'Hi Sneha, any book recommendations lately?', sentAt: now.subtract(Duration(hours: 4))),
        ChatMessage(id: 'm5', senderId: 'p6', text: 'Always! Just finished a great one, sending it over.', sentAt: now.subtract(Duration(hours: 3))),
      ],
    ),
  ];
}
