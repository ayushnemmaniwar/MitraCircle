import type { AppData, Profile } from '../types'

const avatars = [
  'photo-1500648767791-00dcc994a43e', 'photo-1534528741775-53994a69daeb',
  'photo-1506794778202-cad84cf45f1d', 'photo-1524504388940-b1c1722653e1',
  'photo-1507003211169-0a1dd7228f2d', 'photo-1531123897727-8f129e1688ce',
  'photo-1504593811423-6dd665756598', 'photo-1529139574466-a303027c1d8b',
  'photo-1508214751196-bcfd4ca60f91', 'photo-1517841905240-472988babdf9',
  'photo-1519085360753-af0119f7cbe7', 'photo-1529626455594-4ff0802cfb7e',
  'photo-1506794778202-cad84cf45f1d', 'photo-1508214751196-bcfd4ca60f91',
  'photo-1534528741775-53994a69daeb', 'photo-1500648767791-00dcc994a43e',
  'photo-1524504388940-b1c1722653e1', 'photo-1507003211169-0a1dd7228f2d',
  'photo-1531123897727-8f129e1688ce', 'photo-1504593811423-6dd665756598',
  'photo-1529139574466-a303027c1d8b', 'photo-1517841905240-472988babdf9',
  'photo-1519085360753-af0119f7cbe7', 'photo-1529626455594-4ff0802cfb7e',
  'photo-1500648767791-00dcc994a43e', 'photo-1534528741775-53994a69daeb',
]
const image = (index: number) => `https://images.unsplash.com/${avatars[index % avatars.length]}?auto=format&fit=crop&w=600&h=600&q=85`

export const demoUser: Profile = {
  id: 'me',
  name: 'Ayush Nemmaniwar',
  email: 'ayush@example.com',
  age: 25,
  gender: 'Prefer not to say',
  bio: 'Building meaningful things at work and finding my people in Hyderabad. Always up for a good rally or a book recommendation.',
  city: 'Hyderabad',
  locality: 'Kondapur',
  hometown: 'Nagpur',
  radius: 10,
  school: 'St. Paul High School',
  college: 'VNR VJIET',
  graduationYear: '2022',
  company: 'Salesforce',
  previousCompany: '',
  profession: 'Software Engineer',
  languages: ['English', 'Hindi', 'Telugu'],
  interests: ['Table tennis', 'Technology', 'Reading'],
  avatar: image(2),
  joinedAt: '2025-09-01',
  distance: 0,
  visible: true,
}

type SeedProfile = Omit<Profile, 'email' | 'avatar' | 'id'> & { name: string }
const seeds: SeedProfile[] = [
  { name: 'Rahul Sharma', age: 26, bio: 'Weekend badminton player, weekday product person. New to Kondapur and always looking for a good chai spot.', city: 'Hyderabad', locality: 'Kondapur', hometown: 'Nagpur', radius: 10, school: 'Delhi Public School', college: 'VNR VJIET', graduationYear: '2021', company: 'Salesforce', previousCompany: 'TCS', profession: 'Product Manager', languages: ['Telugu', 'English', 'Hindi'], interests: ['Badminton', 'Travel', 'Technology'], joinedAt: '2026-10-03', distance: 2.1, visible: true },
  { name: 'Ananya Reddy', age: 24, bio: 'Designer by day, amateur photographer by golden hour. Here to make this city feel a little smaller.', city: 'Hyderabad', locality: 'Gachibowli', hometown: 'Vijayawada', radius: 5, school: 'Narayana School', college: 'BITS Pilani', graduationYear: '2023', company: 'Microsoft', previousCompany: '', profession: 'Product Designer', languages: ['Telugu', 'English'], interests: ['Photography', 'Travel', 'Music'], joinedAt: '2026-11-10', distance: 4.8, visible: true },
  { name: 'Karthik Varma', age: 28, bio: 'Moved back to Hyderabad after a few years away. Into long runs, good coffee and better conversations.', city: 'Hyderabad', locality: 'Madhapur', hometown: 'Visakhapatnam', radius: 10, school: 'Sri Chaitanya', college: 'IIT Madras', graduationYear: '2020', company: 'Amazon', previousCompany: 'Flipkart', profession: 'Software Engineer', languages: ['Telugu', 'English', 'Tamil'], interests: ['Fitness', 'Reading', 'Food'], joinedAt: '2026-09-21', distance: 5.2, visible: true },
  { name: 'Priya Nair', age: 27, bio: 'People person, travel planner, and enthusiastic home cook. Looking for my badminton doubles partner.', city: 'Hyderabad', locality: 'Hitech City', hometown: 'Kochi', radius: 10, school: 'Kendriya Vidyalaya', college: 'NIT Calicut', graduationYear: '2021', company: 'Salesforce', previousCompany: '', profession: 'Marketing Manager', languages: ['Malayalam', 'English', 'Hindi'], interests: ['Badminton', 'Food', 'Travel'], joinedAt: '2026-08-13', distance: 3.3, visible: true },
  { name: 'Arjun Mehta', age: 25, bio: 'Recently moved from Pune. A curious mind, an amateur guitarist, and a serious fan of filter coffee.', city: 'Hyderabad', locality: 'Kondapur', hometown: 'Pune', radius: 5, school: 'DAV Public School', college: 'VNR VJIET', graduationYear: '2022', company: 'Google', previousCompany: '', profession: 'Data Analyst', languages: ['English', 'Hindi', 'Marathi'], interests: ['Music', 'Technology', 'Cricket'], joinedAt: '2026-12-02', distance: 1.4, visible: true },
  { name: 'Sneha Kulkarni', age: 26, bio: 'Reading three books at once and still somehow finishing none. Let’s fix that over a coffee.', city: 'Hyderabad', locality: 'Jubilee Hills', hometown: 'Mumbai', radius: 10, school: 'St. Josephs Convent', college: 'Pune University', graduationYear: '2021', company: 'Deloitte', previousCompany: 'Infosys', profession: 'Consultant', languages: ['Marathi', 'Hindi', 'English'], interests: ['Reading', 'Movies', 'Food'], joinedAt: '2026-07-24', distance: 7.8, visible: true },
  { name: 'Vikram Raju', age: 29, bio: 'Startup builder who believes every problem is better solved after a game of table tennis.', city: 'Hyderabad', locality: 'Manikonda', hometown: 'Warangal', radius: 10, school: 'St. Peters High School', college: 'VNR VJIET', graduationYear: '2019', company: 'Amazon', previousCompany: 'Salesforce', profession: 'Engineering Manager', languages: ['Telugu', 'English', 'Hindi'], interests: ['Table tennis', 'Entrepreneurship', 'Cricket'], joinedAt: '2026-11-16', distance: 8.2, visible: true },
  { name: 'Meera Krishnan', age: 23, bio: 'A software developer finding her feet in Hyderabad. I love live music and spontaneous weekend plans.', city: 'Hyderabad', locality: 'Miyapur', hometown: 'Chennai', radius: 10, school: 'PSBB School', college: 'VNR VJIET', graduationYear: '2024', company: 'Infosys', previousCompany: '', profession: 'Software Developer', languages: ['Tamil', 'English', 'Telugu'], interests: ['Music', 'Movies', 'Badminton'], joinedAt: '2026-10-31', distance: 9.1, visible: true },
  { name: 'Siddharth Rao', age: 27, bio: 'Hyderabad native, novice cyclist, lifelong learner. Happy to swap book and restaurant recs.', city: 'Hyderabad', locality: 'Banjara Hills', hometown: 'Hyderabad', radius: 10, school: 'Oakridge International', college: 'IIIT Hyderabad', graduationYear: '2021', company: 'Microsoft', previousCompany: '', profession: 'Research Engineer', languages: ['Telugu', 'English'], interests: ['Technology', 'Reading', 'Fitness'], joinedAt: '2026-06-18', distance: 8.9, visible: true },
  { name: 'Divya Iyer', age: 25, bio: 'A marketer with a soft spot for old movies, good playlists, and exploring new corners of the city.', city: 'Hyderabad', locality: 'Kukatpally', hometown: 'Coimbatore', radius: 10, school: 'Amrita Vidyalayam', college: 'Osmania University', graduationYear: '2022', company: 'Swiggy', previousCompany: '', profession: 'Brand Strategist', languages: ['Tamil', 'English', 'Hindi'], interests: ['Movies', 'Food', 'Photography'], joinedAt: '2026-12-05', distance: 6.7, visible: true },
  { name: 'Nikhil Desai', age: 26, bio: 'Building useful software and trying to get better at football. Tell me your favorite local biryani place.', city: 'Hyderabad', locality: 'Gachibowli', hometown: 'Ahmedabad', radius: 5, school: 'St. Xaviers High School', college: 'NIT Warangal', graduationYear: '2022', company: 'Google', previousCompany: 'Accenture', profession: 'Software Engineer', languages: ['Gujarati', 'Hindi', 'English'], interests: ['Football', 'Technology', 'Food'], joinedAt: '2026-09-09', distance: 3.7, visible: true },
  { name: 'Farah Khan', age: 24, bio: 'Living for good conversations and trying new recipes. Hyderabad has the best food, prove me wrong.', city: 'Hyderabad', locality: 'Madhapur', hometown: 'Lucknow', radius: 10, school: 'City Montessori School', college: 'Osmania University', graduationYear: '2023', company: 'Microsoft', previousCompany: '', profession: 'UX Researcher', languages: ['Hindi', 'English', 'Urdu'], interests: ['Food', 'Reading', 'Travel'], joinedAt: '2026-11-27', distance: 4.4, visible: true },
  { name: 'Aditya Rao', age: 28, bio: 'Weekend cricket, weekday code. Always down for exploring a new café or a low-key hike.', city: 'Hyderabad', locality: 'Hitech City', hometown: 'Bengaluru', radius: 10, school: 'National Public School', college: 'PES University', graduationYear: '2020', company: 'Amazon', previousCompany: 'Oracle', profession: 'Product Designer', languages: ['Kannada', 'English', 'Hindi'], interests: ['Cricket', 'Travel', 'Photography'], joinedAt: '2026-08-01', distance: 3.1, visible: true },
  { name: 'Ishita Bose', age: 25, bio: 'Bookstore browser, museum wanderer and enthusiastic beginner at pretty much every sport.', city: 'Hyderabad', locality: 'Jubilee Hills', hometown: 'Kolkata', radius: 10, school: 'Loreto House', college: 'Jadavpur University', graduationYear: '2022', company: 'Deloitte', previousCompany: '', profession: 'Consultant', languages: ['Bengali', 'English', 'Hindi'], interests: ['Reading', 'Travel', 'Movies'], joinedAt: '2026-10-12', distance: 7.4, visible: true },
  { name: 'Rohit Kumar', age: 27, bio: 'Finding the best running route in the city, one wrong turn at a time. Join me for a Sunday run?', city: 'Hyderabad', locality: 'Manikonda', hometown: 'Patna', radius: 10, school: 'DAV Public School', college: 'IIT Hyderabad', graduationYear: '2021', company: 'Salesforce', previousCompany: '', profession: 'Software Engineer', languages: ['Hindi', 'English', 'Telugu'], interests: ['Fitness', 'Cricket', 'Technology'], joinedAt: '2026-07-03', distance: 8.5, visible: true },
  { name: 'Pooja Menon', age: 26, bio: 'A little bit of everything: yoga, playlists, new recipes, and the occasional overplanned trip.', city: 'Hyderabad', locality: 'Kondapur', hometown: 'Thrissur', radius: 3, school: 'Sacred Heart Convent', college: 'BITS Pilani', graduationYear: '2021', company: 'Swiggy', previousCompany: '', profession: 'Operations Lead', languages: ['Malayalam', 'English', 'Hindi'], interests: ['Fitness', 'Food', 'Travel'], joinedAt: '2026-10-28', distance: 1.9, visible: true },
  { name: 'Tarun Goud', age: 24, bio: 'If there’s a table tennis table, I’m in. Also learning photography and always up for a city walk.', city: 'Hyderabad', locality: 'Kukatpally', hometown: 'Nizamabad', radius: 10, school: 'Narayana School', college: 'VNR VJIET', graduationYear: '2023', company: 'TCS', previousCompany: '', profession: 'Software Developer', languages: ['Telugu', 'English'], interests: ['Table tennis', 'Photography', 'Cricket'], joinedAt: '2026-11-19', distance: 6.4, visible: true },
  { name: 'Aditi Shah', age: 27, bio: 'Marketing, music festivals and an ever-growing list of restaurants to try. Happy to share the list.', city: 'Bengaluru', locality: 'Indiranagar', hometown: 'Surat', radius: 10, school: 'DPS Surat', college: 'NIT Surat', graduationYear: '2020', company: 'Google', previousCompany: '', profession: 'Marketing Manager', languages: ['Gujarati', 'Hindi', 'English'], interests: ['Music', 'Food', 'Travel'], joinedAt: '2026-08-17', distance: 0, visible: true },
  { name: 'Manish Bhat', age: 29, bio: 'Bengaluru-based backend engineer. Big on football, better coffee and weekend road trips.', city: 'Bengaluru', locality: 'Koramangala', hometown: 'Mysuru', radius: 10, school: 'Mysore Public School', college: 'RV College of Engineering', graduationYear: '2019', company: 'Microsoft', previousCompany: 'Amazon', profession: 'Software Engineer', languages: ['Kannada', 'English', 'Hindi'], interests: ['Football', 'Travel', 'Technology'], joinedAt: '2026-06-30', distance: 0, visible: true },
  { name: 'Kavya Srinivas', age: 25, bio: 'Chennai-born, Bengaluru-based. I collect cookbooks and recommendations for places with live music.', city: 'Bengaluru', locality: 'Whitefield', hometown: 'Chennai', radius: 10, school: 'Vidya Mandir', college: 'Anna University', graduationYear: '2022', company: 'Infosys', previousCompany: '', profession: 'Data Analyst', languages: ['Tamil', 'English', 'Kannada'], interests: ['Food', 'Music', 'Reading'], joinedAt: '2026-09-15', distance: 0, visible: true },
  { name: 'Sana Qureshi', age: 24, bio: 'Pune local who loves slow Sunday mornings, poetry and trying restaurants before they get popular.', city: 'Pune', locality: 'Koregaon Park', hometown: 'Bhopal', radius: 10, school: 'St. Josephs Convent', college: 'Fergusson College', graduationYear: '2023', company: 'Deloitte', previousCompany: '', profession: 'Consultant', languages: ['Hindi', 'English', 'Urdu'], interests: ['Reading', 'Food', 'Movies'], joinedAt: '2026-10-06', distance: 0, visible: true },
  { name: 'Dev Malhotra', age: 28, bio: 'Pune-based founder exploring what comes after the workday. Usually somewhere between a pitch deck and a cricket match.', city: 'Pune', locality: 'Baner', hometown: 'Delhi', radius: 10, school: 'Modern School', college: 'VNR VJIET', graduationYear: '2020', company: 'Freshworks', previousCompany: '', profession: 'Founder', languages: ['Hindi', 'English', 'Telugu'], interests: ['Entrepreneurship', 'Cricket', 'Technology'], joinedAt: '2026-07-12', distance: 0, visible: true },
  { name: 'Lakshmi Prasad', age: 26, bio: 'Chennai-based developer who finds new neighborhoods by getting slightly lost on purpose.', city: 'Chennai', locality: 'Adyar', hometown: 'Hyderabad', radius: 10, school: 'DAV Girls Senior Secondary', college: 'VNR VJIET', graduationYear: '2021', company: 'Amazon', previousCompany: '', profession: 'Software Engineer', languages: ['Telugu', 'Tamil', 'English'], interests: ['Travel', 'Badminton', 'Photography'], joinedAt: '2026-08-28', distance: 0, visible: true },
  { name: 'Harish Babu', age: 30, bio: 'Chennai is home, but Hyderabad will always have a piece of my heart. Here for old friends and new ones.', city: 'Chennai', locality: 'Velachery', hometown: 'Hyderabad', radius: 10, school: 'St. Anns High School', college: 'VNR VJIET', graduationYear: '2018', company: 'TCS', previousCompany: 'Infosys', profession: 'Engineering Manager', languages: ['Telugu', 'Tamil', 'English'], interests: ['Cricket', 'Technology', 'Food'], joinedAt: '2026-05-19', distance: 0, visible: true },
  { name: 'Nandini Das', age: 23, bio: 'Hyderabad newbie by way of Kolkata. Looking for a walking buddy, a book club, and authentic mishti doi.', city: 'Hyderabad', locality: 'Miyapur', hometown: 'Kolkata', radius: 10, school: 'South Point High School', college: 'Osmania University', graduationYear: '2024', company: 'Accenture', previousCompany: '', profession: 'Business Analyst', languages: ['Bengali', 'Hindi', 'English'], interests: ['Reading', 'Fitness', 'Food'], joinedAt: '2026-12-11', distance: 9.6, visible: true },
  { name: 'Zoya Ali', age: 26, bio: 'Hyderabadi at heart, amateur baker on weekends. I’d love to find a movie night crew.', city: 'Hyderabad', locality: 'Banjara Hills', hometown: 'Hyderabad', radius: 10, school: 'Hyderabad Public School', college: 'BITS Pilani', graduationYear: '2021', company: 'Salesforce', previousCompany: '', profession: 'Software Engineer', languages: ['Urdu', 'Telugu', 'English', 'Hindi'], interests: ['Movies', 'Food', 'Music'], joinedAt: '2026-11-03', distance: 8.6, visible: true },
]

export const mockProfiles: Profile[] = seeds.map((profile, index) => ({
  ...profile,
  id: `person-${index + 1}`,
  email: `person${index + 1}@mitracircle.example`,
  avatar: image(index),
}))

const day = 24 * 60 * 60 * 1000
const now = Date.now()
const seedRequest = (id: string, fromId: string, toId: string, status: 'pending' | 'accepted', daysAgo: number, note?: string) => ({
  id, fromId, toId, status, createdAt: new Date(now - daysAgo * day).toISOString(), ...(note ? { note } : {}),
})

export const createInitialData = (): AppData => ({
  currentUser: demoUser,
  users: mockProfiles,
  requests: [
    seedRequest('request-rahul', 'person-1', 'me', 'pending', 1, 'Hey Ayush! Also from Nagpur & VNR — up for badminton or chai around Kondapur?'),
    seedRequest('request-priya', 'person-4', 'me', 'pending', 3, 'Hi! Saw we both work at Salesforce in Hyderabad. Would love to connect!'),
    seedRequest('request-vikram', 'person-7', 'me', 'pending', 2, 'Hello from a VNR 2019 senior! Happy to swap table tennis & city tips.'),
    seedRequest('request-meera', 'me', 'person-8', 'pending', 1, 'Hey Meera! Saw you went to VNR too — hope Hyderabad is treating you well.'),
    seedRequest('request-arjun', 'me', 'person-5', 'accepted', 8),
    seedRequest('request-sneha', 'person-6', 'me', 'accepted', 12),
  ],
  conversations: [
    {
      id: 'chat-person-5',
      participantId: 'person-5',
      messages: [
        { id: 'm1', senderId: 'person-5', text: 'Hey Ayush! Saw we both went to VNR. Small world 🙂', sentAt: new Date(now - 90 * 60 * 1000).toISOString() },
        { id: 'm2', senderId: 'me', text: 'It really is! What batch were you?', sentAt: new Date(now - 85 * 60 * 1000).toISOString() },
        { id: 'm3', senderId: 'person-5', text: '2022. We should grab coffee sometime!', sentAt: new Date(now - 80 * 60 * 1000).toISOString() },
      ],
    },
    {
      id: 'chat-person-6',
      participantId: 'person-6',
      messages: [
        { id: 'm4', senderId: 'me', text: 'Hi Sneha, any book recommendations lately?', sentAt: new Date(now - 4 * 60 * 60 * 1000).toISOString() },
        { id: 'm5', senderId: 'person-6', text: 'Always! I just finished a great one. I’ll send it over.', sentAt: new Date(now - 3 * 60 * 60 * 1000).toISOString() },
      ],
    },
  ],
  blockedIds: [],
})

export const languageOptions = ['English', 'Hindi', 'Telugu', 'Tamil', 'Kannada', 'Malayalam', 'Marathi', 'Bengali', 'Other']
export const interestOptions = ['Cricket', 'Football', 'Badminton', 'Table tennis', 'Travel', 'Reading', 'Movies', 'Music', 'Technology', 'Photography', 'Fitness', 'Food', 'Entrepreneurship']
export const localities = ['Kondapur', 'Madhapur', 'Gachibowli', 'Kukatpally', 'Miyapur', 'Banjara Hills', 'Hitech City', 'Jubilee Hills', 'Manikonda']
