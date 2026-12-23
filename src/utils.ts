import type { AppData, Profile } from './types'

export const sharedDetails = (user: Profile, other: Profile) => {
  const shared: string[] = []
  if (user.college && user.college === other.college) shared.push(`Both studied at ${other.college}`)
  if (user.school && user.school === other.school) shared.push(`Both went to ${other.school}`)
  if (user.company && user.company === other.company) shared.push(`You both work at ${other.company}`)
  if (user.hometown && user.hometown === other.hometown) shared.push(`Both from ${other.hometown}`)
  user.languages.filter((value) => other.languages.includes(value)).slice(0, 2).forEach((value) => shared.push(`Both speak ${value}`))
  user.interests.filter((value) => other.interests.includes(value)).slice(0, 2).forEach((value) => shared.push(`Both enjoy ${value.toLowerCase()}`))
  return shared
}

export const matchingScore = (user: Profile, other: Profile) => {
  const factors = [
    user.college && user.college === other.college,
    user.school && user.school === other.school,
    user.company && user.company === other.company,
    user.hometown && user.hometown === other.hometown,
    user.languages.some((value) => other.languages.includes(value)),
    user.interests.some((value) => other.interests.includes(value)),
  ]
  return factors.filter(Boolean).length
}

export type SearchFilters = {
  query: string
  city: string
  locality: string
  radius: string
  college: string
  school: string
  company: string
  hometown: string
  language: string
  interest: string
  sort: 'relevance' | 'distance' | 'recent'
}

export const emptyFilters: SearchFilters = {
  query: '', city: '', locality: '', radius: '', college: '', school: '',
  company: '', hometown: '', language: '', interest: '', sort: 'relevance',
}

export const areaProximityLabel = (user: Profile, other: Profile): '' | 'Same area' | 'Nearby' | 'Same city' => {
  if (!other.city || other.city !== user.city) return ''
  if (user.locality && other.locality && user.locality === other.locality) return 'Same area'
  if (other.distance > 0 && other.distance <= 6) return 'Nearby'
  return 'Same city'
}

export const filterProfiles = (profiles: Profile[], filters: SearchFilters, currentUser: Profile) => {
  const query = filters.query.trim().toLowerCase()
  const results = profiles.filter((profile) => {
    if (!profile.visible || profile.id === currentUser.id) return false
    if (query && ![profile.name, profile.college, profile.school, profile.company, profile.locality, profile.city, profile.hometown, ...profile.languages, ...profile.interests].some((field) => field.toLowerCase().includes(query))) return false
    if (filters.city && profile.city !== filters.city) return false
    if (filters.locality && profile.locality !== filters.locality) return false
    if (filters.radius) {
      const band = areaProximityLabel(currentUser, profile)
      if (filters.radius === 'Same area' && band !== 'Same area') return false
      if (filters.radius === 'Nearby' && band !== 'Same area' && band !== 'Nearby') return false
      if (filters.radius === 'Same city' && profile.city !== currentUser.city) return false
    }
    if (filters.college && profile.college !== filters.college) return false
    if (filters.school && profile.school !== filters.school) return false
    if (filters.company && profile.company !== filters.company) return false
    if (filters.hometown && profile.hometown !== filters.hometown) return false
    if (filters.language && !profile.languages.includes(filters.language)) return false
    if (filters.interest && !profile.interests.includes(filters.interest)) return false
    return true
  })
  if (filters.sort === 'distance') {
    const rank = (profile: Profile) => {
      const band = areaProximityLabel(currentUser, profile)
      return band === 'Same area' ? 0 : band === 'Nearby' ? 1 : band === 'Same city' ? 2 : 3
    }
    return results.sort((a, b) => rank(a) - rank(b) || matchingScore(currentUser, b) - matchingScore(currentUser, a))
  }
  if (filters.sort === 'recent') return results.sort((a, b) => b.joinedAt.localeCompare(a.joinedAt))
  return results.sort((a, b) => matchingScore(currentUser, b) - matchingScore(currentUser, a))
}

export const isConnected = (data: AppData, profileId: string) => data.requests.some((request) => (
  request.status === 'accepted' &&
  ((request.fromId === data.currentUser.id && request.toId === profileId) ||
    (request.toId === data.currentUser.id && request.fromId === profileId))
))

export const pendingRequest = (data: AppData, profileId: string) => data.requests.find((request) => (
  request.status === 'pending' &&
  ((request.fromId === data.currentUser.id && request.toId === profileId) ||
    (request.toId === data.currentUser.id && request.fromId === profileId))
))

export const profileCompletion = (profile: Profile) => {
  const checks = [profile.name, profile.age, profile.bio, profile.city, profile.locality, profile.hometown, profile.college, profile.company, profile.profession, profile.languages.length, profile.interests.length, profile.avatar]
  return Math.round(checks.filter(Boolean).length / checks.length * 100)
}

export const timeLabel = (value: string) => {
  const date = new Date(value)
  const now = new Date()
  return date.toDateString() === now.toDateString()
    ? date.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })
    : date.toLocaleDateString([], { month: 'short', day: 'numeric' })
}

export const initials = (name: string) => name.split(/\s+/).slice(0, 2).map((part) => part[0]).join('').toUpperCase()
