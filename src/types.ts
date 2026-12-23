export type Profile = {
  id: string
  name: string
  email: string
  age?: number
  gender?: string
  bio: string
  city: string
  locality: string
  hometown: string
  radius: number
  school: string
  college: string
  graduationYear: string
  company: string
  previousCompany: string
  profession: string
  languages: string[]
  interests: string[]
  avatar: string
  joinedAt: string
  distance: number
  visible: boolean
  whoCanSee?: 'everyone' | 'same_college' | 'women_only'
  hideCompanyUntilConnected?: boolean
}

export type ConnectionRequest = {
  id: string
  fromId: string
  toId: string
  status: 'pending' | 'accepted' | 'rejected' | 'cancelled'
  createdAt: string
}

export type ChatMessage = {
  id: string
  senderId: string
  text: string
  sentAt: string
}

export type Conversation = {
  id: string
  participantId: string
  messages: ChatMessage[]
}

export type AppData = {
  currentUser: Profile
  users: Profile[]
  requests: ConnectionRequest[]
  conversations: Conversation[]
  blockedIds: string[]
}

export type Page = 'Discover' | 'Search' | 'Connections' | 'Messages' | 'My Profile'
