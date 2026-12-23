import { useEffect, useMemo, useState, type FormEvent, type ReactNode } from 'react'
import {
  ArrowDownUp, ArrowLeft, ArrowRight, Bell, BookOpen, BriefcaseBusiness, Check, ChevronDown,
  ChevronRight, Compass, GraduationCap, Heart, Home, Languages, MapPin, Menu, MessageCircle,
  MoreHorizontal, Plus, Search, Send, Settings2, ShieldCheck, SlidersHorizontal, Sparkles, UserRound,
  Users, X, Zap,
} from 'lucide-react'
import { Avatar, CloseButton, ConnectionAction, EmptyState, ProfileCard, SendButton } from './components'
import { createInitialData, interestOptions, languageOptions, localities } from './data/mockUsers'
import type { AppData, ConnectionRequest, Page, Profile } from './types'
import { DAILY_REQUEST_LIMIT, emptyFilters, filterProfiles, isConnected, matchingScore, pendingRequest, profileCompletion, requestsSentToday, sharedDetails, timeLabel, type SearchFilters } from './utils'
import './styles.css'

const storageKey = 'mitracircle-prototype-v1'
const navItems: { name: Page; icon: typeof Compass }[] = [
  { name: 'Discover', icon: Compass },
  { name: 'Search', icon: Search },
  { name: 'Connections', icon: Users },
  { name: 'Messages', icon: MessageCircle },
  { name: 'My Profile', icon: UserRound },
]

function readSavedData(): AppData {
  const saved = localStorage.getItem(storageKey)
  if (!saved) return createInitialData()
  try {
    const parsed = JSON.parse(saved) as AppData
    if (parsed.currentUser && Array.isArray(parsed.users) && Array.isArray(parsed.requests) && Array.isArray(parsed.conversations)) {
      return { ...parsed, blockedIds: parsed.blockedIds ?? [] }
    }
  } catch {
    localStorage.removeItem(storageKey)
  }
  return createInitialData()
}

function makeId() {
  return typeof crypto !== 'undefined' && 'randomUUID' in crypto ? crypto.randomUUID() : `${Date.now()}-${Math.random().toString(16).slice(2)}`
}

function App() {
  const [data, setData] = useState<AppData>(readSavedData)
  const [page, setPage] = useState<Page>('Discover')
  const [selectedProfile, setSelectedProfile] = useState<Profile | null>(null)
  const [toast, setToast] = useState('')
  const [showMobileNav, setShowMobileNav] = useState(false)
  const [showRegistration, setShowRegistration] = useState(false)
  const [activeChat, setActiveChat] = useState('')
  const [requestTarget, setRequestTarget] = useState<Profile | null>(null)

  useEffect(() => {
    localStorage.setItem(storageKey, JSON.stringify(data))
  }, [data])

  useEffect(() => {
    if (!toast) return
    const timeout = window.setTimeout(() => setToast(''), 3000)
    return () => window.clearTimeout(timeout)
  }, [toast])

  const visibleUsers = useMemo(() => data.users.filter((user) => user.id !== data.currentUser.id && user.visible && !data.blockedIds.includes(user.id)), [data.users, data.currentUser.id, data.blockedIds])
  const requestCounts = useMemo(() => data.requests.filter((item) => item.status === 'pending' && item.toId === data.currentUser.id && !data.blockedIds.includes(item.fromId)).length, [data])
  const sentToday = useMemo(() => requestsSentToday(data), [data])
  const requestsLeft = Math.max(0, DAILY_REQUEST_LIMIT - sentToday)
  const connections = useMemo(() => data.requests.filter((item) => item.status === 'accepted' && (item.fromId === data.currentUser.id || item.toId === data.currentUser.id)), [data])

  function navigate(nextPage: Page) {
    setPage(nextPage)
    setShowMobileNav(false)
    setSelectedProfile(null)
    setShowRegistration(false)
  }

  function saveProfile(updated: Profile) {
    setData((current) => ({
      ...current,
      currentUser: updated,
      users: current.users.map((user) => user.id === updated.id ? updated : user),
    }))
    setToast('Your profile has been updated')
  }

  function connect(profile: Profile) {
    const existing = pendingRequest(data, profile.id)
    if (existing) {
      if (existing.toId === data.currentUser.id) {
        setData((current) => ({
          ...current,
          requests: current.requests.map((request) => request.id === existing.id ? { ...request, status: 'accepted' } : request),
        }))
        setToast(`You and ${profile.name.split(' ')[0]} are now connected`)
      }
      return
    }
    if (requestsLeft <= 0) {
      setToast(`Daily limit reached (${DAILY_REQUEST_LIMIT}/day) — try again tomorrow to keep inboxes calm`)
      return
    }
    setRequestTarget(profile)
  }

  function sendConnectionRequest(profile: Profile, note: string) {
    const request: ConnectionRequest = { id: makeId(), fromId: data.currentUser.id, toId: profile.id, status: 'pending', createdAt: new Date().toISOString(), note: note.trim() }
    setData((current) => ({ ...current, requests: [...current.requests, request] }))
    setRequestTarget(null)
    setToast(`Intro request sent to ${profile.name.split(' ')[0]} (${Math.max(0, requestsLeft - 1)} left today)`)
  }

  function blockPerson(profile: Profile) {
    setData((current) => ({
      ...current,
      blockedIds: [...new Set([...current.blockedIds, profile.id])],
      requests: current.requests.map((item) => item.status === 'pending' && (item.fromId === profile.id || item.toId === profile.id) ? { ...item, status: 'rejected' } : item),
    }))
    setSelectedProfile(null)
    setToast(`${profile.name.split(' ')[0]} is hidden from your discovery`)
  }

  function updateRequest(id: string, status: ConnectionRequest['status']) {
    const request = data.requests.find((item) => item.id === id)
    if (!request) return
    setData((current) => ({ ...current, requests: current.requests.map((item) => item.id === id ? { ...item, status } : item) }))
    if (status === 'accepted') setToast('Connection accepted — you can start a conversation')
    else if (status === 'rejected') setToast('Request declined')
    else setToast('Connection request cancelled')
  }

  function openChat(profile: Profile) {
    if (!isConnected(data, profile.id)) {
      setToast('Connect first to start a conversation')
      return
    }
    setData((current) => current.conversations.some((conversation) => conversation.participantId === profile.id)
      ? current
      : { ...current, conversations: [...current.conversations, { id: `chat-${profile.id}`, participantId: profile.id, messages: [] }] })
    setActiveChat(profile.id)
    setPage('Messages')
    setSelectedProfile(null)
  }

  function openProfile(profile: Profile) {
    setSelectedProfile(profile)
  }

  function resetDemo() {
    const initial = createInitialData()
    setData(initial)
    setPage('Discover')
    setShowRegistration(false)
    setSelectedProfile(null)
    setToast('Demo data has been reset')
  }

  return (
    <div className="app-shell">
      {!showRegistration ? (
        <>
          <aside className={`sidebar ${showMobileNav ? 'sidebar-open' : ''}`}>
            <div className="brand"><span className="brand-mark"><span /><span /><span /></span><span className="brand-name">mitra<span>circle</span></span></div>
            <div className="sidebar-label">YOUR SPACE</div>
            <nav className="primary-nav">
              {navItems.map(({ name, icon: Icon }) => (
                <button key={name} className={`nav-item ${page === name ? 'nav-active' : ''}`} onClick={() => navigate(name)}>
                  <Icon size={19} strokeWidth={1.8} /><span>{name}</span>
                  {name === 'Connections' && requestCounts > 0 && <span className="nav-count">{requestCounts}</span>}
                </button>
              ))}
            </nav>
            <div className="sidebar-note">
              <div className="note-icon"><Heart size={15} /></div>
              <p>Good connections make any city feel like home.</p>
              <span>Pass it on ✨</span>
            </div>
            <div className="sidebar-bottom">
              <div className="sidebar-user">
                <Avatar profile={data.currentUser} size="sm" />
                <div className="sidebar-user-copy"><strong>{data.currentUser.name}</strong><span>{data.currentUser.city}</span></div>
                <button className="more-button" aria-label="Open profile" onClick={() => navigate('My Profile')}><MoreHorizontal size={18} /></button>
              </div>
              <button className="demo-account-button" onClick={() => { setShowRegistration(true); setShowMobileNav(false) }}><Plus size={14} /> Create another account</button>
            </div>
          </aside>
          {showMobileNav && <button className="mobile-scrim" aria-label="Close menu" onClick={() => setShowMobileNav(false)} />}
          <main className="main-area">
            <header className="topbar">
              <button className="mobile-menu icon-button" aria-label="Open navigation" onClick={() => setShowMobileNav(!showMobileNav)}><Menu size={20} /></button>
              <div className="breadcrumb">Your circle <ChevronRight size={14} /><strong>{page}</strong></div>
              <div className="topbar-right">
                <span className="city-pill"><MapPin size={14} /> {data.currentUser.city} <ChevronDown size={13} /></span>
                <button className="icon-button notification-button" aria-label={`${requestCounts} new requests`} onClick={() => navigate('Connections')}><Bell size={18} />{requestCounts > 0 && <i />}</button>
                <button className="top-avatar-button" onClick={() => navigate('My Profile')} aria-label="Open your profile"><Avatar profile={data.currentUser} size="sm" /></button>
              </div>
            </header>
            <div className="page-content">
              {page === 'Discover' && <DiscoverPage data={data} users={visibleUsers} onOpen={openProfile} onConnect={connect} onMessage={openChat} onSearch={() => navigate('Search')} />}
              {page === 'Search' && <SearchPage data={data} users={visibleUsers} onOpen={openProfile} onConnect={connect} onMessage={openChat} />}
              {page === 'Connections' && <ConnectionsPage data={data} requestsLeft={requestsLeft} onOpen={openProfile} onMessage={openChat} onUpdate={updateRequest} onBlock={blockPerson} onDiscover={() => navigate('Discover')} />}
              {page === 'Messages' && <MessagesPage data={data} activeChat={activeChat} setActiveChat={setActiveChat} onOpen={openProfile} onSend={(participantId, text) => {
                setData((current) => ({ ...current, conversations: current.conversations.map((conversation) => conversation.participantId === participantId ? { ...conversation, messages: [...conversation.messages, { id: makeId(), senderId: current.currentUser.id, text, sentAt: new Date().toISOString() }] } : conversation) }))
              }} />}
              {page === 'My Profile' && <MyProfilePage data={data} onSave={saveProfile} onReset={resetDemo} onCreateAccount={() => setShowRegistration(true)} />}
            </div>
          </main>
          <nav className="mobile-bottom-nav">
            {navItems.map(({ name, icon: Icon }) => <button key={name} className={page === name ? 'mobile-nav-active' : ''} onClick={() => navigate(name)} aria-label={name}><Icon size={19} /><span>{name === 'My Profile' ? 'Profile' : name}</span></button>)}
          </nav>
          {selectedProfile && <ProfileModal profile={selectedProfile} data={data} onClose={() => setSelectedProfile(null)} onConnect={connect} onMessage={openChat} onBlock={() => blockPerson(selectedProfile)} onReport={() => setToast('Thanks for letting us know. Your report has been recorded for this prototype.')} />}
          {requestTarget && <IntroRequestModal profile={requestTarget} currentUser={data.currentUser} requestsLeft={requestsLeft} onClose={() => setRequestTarget(null)} onSend={(note) => sendConnectionRequest(requestTarget, note)} />}
          {toast && <div className="toast"><span className="toast-check"><Check size={15} /></span>{toast}<button aria-label="Dismiss notification" onClick={() => setToast('')}><X size={15} /></button></div>}
        </>
      ) : <RegistrationPage onComplete={(profile) => {
        setData((current) => ({ ...current, currentUser: profile, users: [...current.users.filter((user) => user.id !== profile.id), profile] }))
        setShowRegistration(false)
        setPage('Discover')
        setToast(`Welcome to your circle, ${profile.name.split(' ')[0]}!`)
      }} onBack={() => setShowRegistration(false)} />}
    </div>
  )
}

function PageHeading({ eyebrow, title, subtitle, action }: { eyebrow: string; title: string; subtitle?: string; action?: ReactNode }) {
  return <div className="page-heading"><div><span className="eyebrow">{eyebrow}</span><h1>{title}</h1>{subtitle && <p>{subtitle}</p>}</div>{action && <div className="heading-action">{action}</div>}</div>
}

function DiscoverPage({ data, users, onOpen, onConnect, onMessage, onSearch }: {
  data: AppData; users: Profile[]; onOpen: (profile: Profile) => void; onConnect: (profile: Profile) => void; onMessage: (profile: Profile) => void; onSearch: () => void
}) {
  const firstName = data.currentUser.name.split(' ')[0]
  const suggestions = [...users].sort((a, b) => matchingScore(data.currentUser, b) - matchingScore(data.currentUser, a)).slice(0, 4)
  const nearby = users.filter((user) => user.city === data.currentUser.city && user.distance <= data.currentUser.radius).sort((a, b) => a.distance - b.distance).slice(0, 4)
  const sameCollege = users.filter((user) => user.college && user.college === data.currentUser.college).slice(0, 4)
  const sameCompany = users.filter((user) => user.company && user.company === data.currentUser.company).slice(0, 4)
  const sameLanguage = users.filter((user) => user.languages.some((language) => data.currentUser.languages.includes(language))).slice(0, 4)
  const sections = [
    { title: 'Around your corner', subtitle: 'People nearby, just a little closer to home.', icon: MapPin, items: nearby },
    { title: 'Your campus, your people', subtitle: `Familiar faces from ${data.currentUser.college || 'your college'}.`, icon: GraduationCap, items: sameCollege },
    { title: 'Work has its perks', subtitle: `Find people from ${data.currentUser.company || 'your professional circle'}.`, icon: BriefcaseBusiness, items: sameCompany },
    { title: 'A familiar hello', subtitle: `Connect over a language you both speak.`, icon: Languages, items: sameLanguage },
  ]
  return (
    <>
      <section className="welcome-banner">
        <div className="welcome-copy"><span className="eyebrow eyebrow-light">WEDNESDAY, DECEMBER 23</span><h1>Good morning, {firstName}<span className="wave">✦</span></h1><p>Find people who share your world.</p><button className="button button-white" onClick={onSearch}><Search size={16} /> Find your people <ArrowRight size={15} /></button></div>
        <div className="welcome-art" aria-hidden="true"><span className="orbit orbit-one" /><span className="orbit orbit-two" /><span className="art-spark spark-a">✦</span><span className="art-spark spark-b">✧</span><div className="art-avatar art-avatar-one">A</div><div className="art-avatar art-avatar-two">R</div><div className="art-avatar art-avatar-three">M</div><div className="art-center"><Heart size={24} fill="currentColor" /></div><span className="art-caption">your circle starts here</span></div>
      </section>
      <section className="discover-section featured-section">
        <div className="section-heading"><div><span className="eyebrow"><Sparkles size={13} /> MADE FOR YOU</span><h2>People you might click with</h2><p>Thoughtful matches, starting with what you have in common.</p></div><button className="link-button" onClick={onSearch}>See all <ArrowRight size={15} /></button></div>
        {suggestions.length ? <div className="profile-grid">{suggestions.map((profile) => <ProfileCard key={profile.id} profile={profile} data={data} onOpen={onOpen} onConnect={onConnect} onMessage={onMessage} />)}</div> : <EmptyState icon={Users} title="Your circle is waiting" description="Try changing your discovery radius or search for people by shared interests." action="Open search" onAction={onSearch} />}
      </section>
      {sections.map(({ title, subtitle, icon: Icon, items }) => items.length > 0 && (
        <section className="discover-section" key={title}>
          <div className="section-heading section-heading-small"><div><span className="section-icon"><Icon size={16} /></span><h2>{title}</h2><p>{subtitle}</p></div><button className="link-button" onClick={onSearch}>Explore <ArrowRight size={15} /></button></div>
          <div className="profile-grid profile-grid-compact">{items.map((profile) => <ProfileCard key={profile.id} profile={profile} data={data} onOpen={onOpen} onConnect={onConnect} onMessage={onMessage} compact />)}</div>
        </section>
      ))}
      <section className="little-prompt"><span className="prompt-icon"><Heart size={17} /></span><div><strong>Good things grow from a simple hello.</strong><span>Your next friend might be one connection away.</span></div><button onClick={onSearch}>Explore your city <ArrowRight size={15} /></button></section>
    </>
  )
}

function SearchPage({ data, users, onOpen, onConnect, onMessage }: { data: AppData; users: Profile[]; onOpen: (profile: Profile) => void; onConnect: (profile: Profile) => void; onMessage: (profile: Profile) => void }) {
  const [filters, setFilters] = useState<SearchFilters>({ ...emptyFilters, city: data.currentUser.city })
  const [draft, setDraft] = useState<SearchFilters>({ ...emptyFilters, city: data.currentUser.city })
  const results = useMemo(() => filterProfiles(users, filters, data.currentUser), [users, filters, data.currentUser])
  const selectOptions = {
    city: [...new Set(users.map((user) => user.city))],
    locality: localities,
    college: [...new Set(users.map((user) => user.college).filter(Boolean))].sort(),
    school: [...new Set(users.map((user) => user.school).filter(Boolean))].sort(),
    company: [...new Set(users.map((user) => user.company).filter(Boolean))].sort(),
    hometown: [...new Set(users.map((user) => user.hometown).filter(Boolean))].sort(),
    language: languageOptions,
    interest: interestOptions,
  }
  const filtersList: [keyof SearchFilters, string, string[]][] = [
    ['city', 'City', selectOptions.city], ['locality', 'Locality', selectOptions.locality],
    ['radius', 'Within', ['1', '3', '5', '10', '25'].map((value) => `${value} km`)],
    ['college', 'College', selectOptions.college], ['school', 'School', selectOptions.school],
    ['company', 'Company', selectOptions.company], ['hometown', 'Hometown', selectOptions.hometown],
    ['language', 'Language', selectOptions.language], ['interest', 'Interest', selectOptions.interest],
  ]
  function updateDraft(key: keyof SearchFilters, value: string) {
    const normalized = key === 'radius' ? value.replace(' km', '') : value
    setDraft((current) => ({ ...current, [key]: normalized }))
  }
  const activeFilters = filtersList.filter(([key]) => Boolean(filters[key]))
  function clearFilters() {
    const cleared = { ...emptyFilters }
    setDraft(cleared)
    setFilters(cleared)
  }
  return (
    <>
      <PageHeading eyebrow="YOUR NEXT HELLO" title="Find your people" subtitle="Search by the places, people and little things you have in common." />
      <div className="search-layout">
        <aside className="filter-panel">
          <div className="filter-title"><div><SlidersHorizontal size={16} /><strong>Filters</strong></div><button className="text-link" onClick={clearFilters}>Clear all</button></div>
          <label className="search-label">Search by name or keyword<div className="search-input-wrap"><Search size={17} /><input placeholder="People, colleges, companies..." value={draft.query} onChange={(event) => updateDraft('query', event.target.value)} /></div></label>
          <div className="filter-grid">
            {filtersList.map(([key, label, options]) => <label className="filter-field" key={key}><span>{label}</span><select value={key === 'radius' && draft.radius ? `${draft.radius} km` : draft[key]} onChange={(event) => updateDraft(key, event.target.value)}><option value="">Any {label.toLowerCase()}</option>{options.map((option) => <option key={option} value={option}>{option}</option>)}</select><ChevronDown size={14} /></label>)}
          </div>
          <div className="filter-footnote"><ShieldCheck size={15} /><span>We only show approximate distance — never exact locations.</span></div>
          <button className="button button-primary apply-button" onClick={() => setFilters({ ...draft })}>Apply filters <ArrowRight size={16} /></button>
        </aside>
        <section className="search-results">
          <div className="results-top"><div><strong>{results.length}</strong> people in your circle{filters.city && <> in <strong>{filters.city}</strong></>}</div><label className="sort-select"><ArrowDownUp size={14} /><span>Sort by</span><select value={filters.sort} onChange={(event) => { const sort = event.target.value as SearchFilters['sort']; setFilters((current) => ({ ...current, sort })); setDraft((current) => ({ ...current, sort })) }}><option value="relevance">Relevance</option><option value="distance">Distance</option><option value="recent">Recently joined</option></select></label></div>
          {activeFilters.length > 0 && <div className="active-chips">{activeFilters.map(([key, label]) => <button className="filter-chip" key={key} onClick={() => { updateDraft(key, ''); setFilters((current) => ({ ...current, [key]: '' })) }}>{label}: {key === 'radius' ? `${filters[key]} km` : filters[key]} <X size={13} /></button>)}</div>}
          {results.length ? <div className="profile-grid search-grid">{results.map((profile) => <ProfileCard key={profile.id} profile={profile} data={data} onOpen={onOpen} onConnect={onConnect} onMessage={onMessage} />)}</div> : <EmptyState icon={Search} title="No people found just yet" description="Try broadening your search or removing a filter to discover more people." action="Clear filters" onAction={clearFilters} />}
        </section>
      </div>
    </>
  )
}

function ConnectionsPage({ data, requestsLeft, onOpen, onMessage, onUpdate, onBlock, onDiscover }: {
  data: AppData; requestsLeft: number; onOpen: (profile: Profile) => void; onMessage: (profile: Profile) => void; onUpdate: (id: string, status: ConnectionRequest['status']) => void; onBlock: (profile: Profile) => void; onDiscover: () => void
}) {
  const [tab, setTab] = useState<'connections' | 'received' | 'sent'>('connections')
  const accepted = data.requests.filter((item) => item.status === 'accepted' && (item.fromId === data.currentUser.id || item.toId === data.currentUser.id))
  const received = data.requests.filter((item) => item.status === 'pending' && item.toId === data.currentUser.id && !data.blockedIds.includes(item.fromId))
  const sent = data.requests.filter((item) => item.status === 'pending' && item.fromId === data.currentUser.id)
  const profilesFor = (items: ConnectionRequest[]) => items.map((request) => ({ request, profile: data.users.find((user) => user.id === (request.fromId === data.currentUser.id ? request.toId : request.fromId)) })).filter((item): item is { request: ConnectionRequest; profile: Profile } => Boolean(item.profile))
  const requests = tab === 'connections' ? profilesFor(accepted) : profilesFor(tab === 'received' ? received : sent)
  return (
    <>
      <PageHeading eyebrow="YOUR PEOPLE" title="Connections" subtitle={`A little more familiar, one connection at a time · ${requestsLeft} of ${DAILY_REQUEST_LIMIT} requests left today.`} action={<button className="button button-primary" onClick={onDiscover}><Plus size={16} /> Meet someone new</button>} />
      <div className="connection-tabs">
        <button className={tab === 'connections' ? 'tab-active' : ''} onClick={() => setTab('connections')}>My connections <span>{accepted.length}</span></button>
        <button className={tab === 'received' ? 'tab-active' : ''} onClick={() => setTab('received')}>Received {received.length > 0 && <span className="tab-count-alert">{received.length}</span>}</button>
        <button className={tab === 'sent' ? 'tab-active' : ''} onClick={() => setTab('sent')}>Sent requests <span>{sent.length}</span></button>
      </div>
      <div className="connections-content">
        {requests.length === 0 ? <EmptyState icon={tab === 'connections' ? Users : tab === 'received' ? Heart : Send} title={tab === 'connections' ? 'Your circle is just getting started' : tab === 'received' ? 'No new requests' : 'No requests sent yet'} description={tab === 'connections' ? 'Find people who share a place, a language, or something you love.' : tab === 'received' ? 'When someone wants to connect, their request will show up here.' : 'Send a request to someone you’d like to get to know.'} action="Discover people" onAction={onDiscover} /> :
          <div className="connection-list">{requests.map(({ request, profile }) => {
            const inbound = request.toId === data.currentUser.id
            return <article className="connection-row" key={request.id}>
              <button className="connection-profile" onClick={() => onOpen(profile)}><Avatar profile={profile} size="md" /><span className="connection-copy"><strong>{profile.name}</strong><small>{profile.profession} at {profile.company || '—'}</small><small className="connection-context">{profile.city} · {profile.college || profile.locality}</small>{tab !== 'connections' && request.note && <span className="request-note">“{request.note}”</span>}</span></button>
              <div className="connection-meta">{tab === 'connections' ? <span className="status-pill status-connected"><Check size={13} /> Connected</span> : <span className="request-date">{timeLabel(request.createdAt)}</span>}
                <div className="connection-actions">
                  {tab === 'connections' ? <button className="button button-primary button-small" onClick={() => onMessage(profile)}><MessageCircle size={15} /> Message</button> :
                    tab === 'received' ? <><ConnectionAction label="Accept" onClick={() => onUpdate(request.id, 'accepted')} /><button className="button button-quiet button-small" onClick={() => onUpdate(request.id, 'rejected')}>Decline</button><button className="button button-quiet button-small danger-text" onClick={() => onBlock(profile)}>Block</button></> :
                    <><span className="status-pill status-pending">Pending</span><button className="button button-quiet button-small" onClick={() => onUpdate(request.id, 'cancelled')}>Cancel</button></>}
                  {!inbound && tab === 'connections' && <button className="icon-button" aria-label="View profile" onClick={() => onOpen(profile)}><ChevronRight size={17} /></button>}
                </div>
              </div>
            </article>
          })}</div>}
      </div>
    </>
  )
}

function MessagesPage({ data, activeChat, setActiveChat, onOpen, onSend }: { data: AppData; activeChat: string; setActiveChat: (id: string) => void; onOpen: (profile: Profile) => void; onSend: (participantId: string, text: string) => void }) {
  const [text, setText] = useState('')
  const [query, setQuery] = useState('')
  const [showList, setShowList] = useState(true)
  const connectedIds = connectionsIds(data)
  const conversations = data.conversations.filter((conversation) => connectedIds.has(conversation.participantId)).map((conversation) => ({ ...conversation, profile: data.users.find((user) => user.id === conversation.participantId) })).filter((item): item is typeof item & { profile: Profile } => Boolean(item.profile))
  const filteredConversations = conversations.filter((conversation) => conversation.profile.name.toLowerCase().includes(query.trim().toLowerCase()))
  const active = conversations.find((conversation) => conversation.participantId === activeChat) ?? conversations[0]
  useEffect(() => { if (!activeChat && conversations[0]) setActiveChat(conversations[0].participantId) }, [activeChat, conversations, setActiveChat])
  function sendMessage(event: FormEvent) {
    event.preventDefault()
    const message = text.trim()
    if (!message || !active || !isConnected(data, active.profile.id)) return
    onSend(active.profile.id, message)
    setText('')
  }
  return (
    <>
      <PageHeading eyebrow="GOOD CONVERSATIONS" title="Messages" subtitle="A place for the conversations that start with a hello." />
      <div className="messages-shell">
        <aside className={`conversation-list ${!showList ? 'conversation-list-hidden-mobile' : ''}`}>
          <div className="conversation-list-head"><strong>Your conversations</strong><span>{conversations.length}</span></div>
          <div className="conversation-search"><Search size={15} /><input placeholder="Search conversations" value={query} onChange={(event) => setQuery(event.target.value)} /></div>
          {conversations.length === 0 ? <div className="conversation-empty"><div className="empty-icon"><MessageCircle size={20} /></div><strong>No conversations yet</strong><span>Accept a connection request to start chatting.</span></div> :
            filteredConversations.length === 0 ? <div className="conversation-empty"><strong>No conversations match</strong><span>Try another name.</span></div> :
            filteredConversations.map((conversation) => {
              const latest = conversation.messages[conversation.messages.length - 1]
              return <button key={conversation.id} className={`conversation-item ${active?.participantId === conversation.participantId ? 'conversation-active' : ''}`} onClick={() => { setActiveChat(conversation.participantId); setShowList(false) }}>
                <Avatar profile={conversation.profile} size="md" online />
                <span className="conversation-copy"><strong>{conversation.profile.name}</strong><small>{latest?.text || 'You’re connected — say hello!'}</small></span>
                {latest && <span className="conversation-time">{timeLabel(latest.sentAt)}</span>}
              </button>
            })}
        </aside>
        <section className={`chat-panel ${showList ? 'chat-panel-hidden-mobile' : ''}`}>
          {active ? <>
            <header className="chat-header"><button className="chat-back icon-button" onClick={() => setShowList(true)} aria-label="Back to conversations"><ArrowLeft size={18} /></button><Avatar profile={active.profile} size="sm" online /><div className="chat-person"><strong>{active.profile.name}</strong><span><i className="green-dot" /> Connected · {active.profile.city}</span></div><button className="icon-button" aria-label="View profile" onClick={() => onOpen(active.profile)}><MoreHorizontal size={18} /></button></header>
            <div className="chat-messages">
              <div className="chat-intro"><Avatar profile={active.profile} size="lg" /><strong>You and {active.profile.name.split(' ')[0]} are connected</strong><span>You both have a little more in common than you thought.</span></div>
              {active.messages.map((message) => <div className={`message-row ${message.senderId === data.currentUser.id ? 'message-mine' : ''}`} key={message.id}>{message.senderId !== data.currentUser.id && <Avatar profile={active.profile} size="sm" />}<div className="message-content"><div className="message-bubble">{message.text}</div><time>{timeLabel(message.sentAt)}</time></div></div>)}
            </div>
            <form className="message-composer" onSubmit={sendMessage}><input value={text} onChange={(event) => setText(event.target.value)} placeholder={`Message ${active.profile.name.split(' ')[0]}...`} aria-label="Message" /><span className="composer-hint">Keep it kind, keep it you</span><SendButton disabled={!text.trim()} /></form>
          </> : <EmptyState icon={MessageCircle} title="Your next conversation starts here" description="When you connect with someone, you can get to know them right here." />}
        </section>
      </div>
    </>
  )
}

function connectionsIds(data: AppData) {
  return new Set(data.requests.filter((request) => request.status === 'accepted' && (request.fromId === data.currentUser.id || request.toId === data.currentUser.id)).map((request) => request.fromId === data.currentUser.id ? request.toId : request.fromId))
}

function ProfileForm({ profile, onSave, onCancel }: { profile: Profile; onSave: (profile: Profile) => void; onCancel: () => void }) {
  const [draft, setDraft] = useState(profile)
  const [error, setError] = useState('')
  function change<K extends keyof Profile>(key: K, value: Profile[K]) {
    setDraft((current) => ({ ...current, [key]: value }))
  }
  function submit(event: FormEvent) {
    event.preventDefault()
    if (!draft.name.trim() || !draft.city.trim()) { setError('Your name and current city are needed.'); return }
    onSave({ ...draft, name: draft.name.trim(), bio: draft.bio.trim() })
  }
  return <form className="profile-edit-form" onSubmit={submit}>
    <div className="edit-form-grid">
      <label>Full name<input value={draft.name} onChange={(event) => change('name', event.target.value)} required /></label>
      <label>Age <span className="optional-label">optional</span><input type="number" min="18" max="100" value={draft.age ?? ''} onChange={(event) => change('age', event.target.value ? Number(event.target.value) : undefined)} /></label>
      <label>Gender <span className="optional-label">optional</span><select value={draft.gender} onChange={(event) => change('gender', event.target.value)}><option value="">Prefer not to say</option><option>Woman</option><option>Man</option><option>Non-binary</option><option>Self-describe</option></select></label>
      <label>Current city<input value={draft.city} onChange={(event) => change('city', event.target.value)} required /></label>
      <label>Current locality<input value={draft.locality} onChange={(event) => change('locality', event.target.value)} /></label>
      <label>Hometown<input value={draft.hometown} onChange={(event) => change('hometown', event.target.value)} /></label>
      <label>Discovery radius<select value={draft.radius} onChange={(event) => change('radius', Number(event.target.value))}>{[1, 3, 5, 10, 25].map((radius) => <option key={radius} value={radius}>{radius} km</option>)}</select></label>
      <label>School<input value={draft.school} onChange={(event) => change('school', event.target.value)} /></label>
      <label>College<input value={draft.college} onChange={(event) => change('college', event.target.value)} /></label>
      <label>Graduation year<input value={draft.graduationYear} onChange={(event) => change('graduationYear', event.target.value)} /></label>
      <label>Current company<input value={draft.company} onChange={(event) => change('company', event.target.value)} /></label>
      <label>Previous company <span className="optional-label">optional</span><input value={draft.previousCompany} onChange={(event) => change('previousCompany', event.target.value)} /></label>
      <label>Profession<input value={draft.profession} onChange={(event) => change('profession', event.target.value)} /></label>
      <label className="edit-full">Profile photo URL<input value={draft.avatar} onChange={(event) => change('avatar', event.target.value)} placeholder="Paste an image URL" /></label>
      <label className="edit-full">A little about you<textarea rows={3} value={draft.bio} onChange={(event) => change('bio', event.target.value)} placeholder="What would you like new friends to know?" /></label>
    </div>
    <MultiSelect label="Languages" options={languageOptions} selected={draft.languages} onChange={(value) => change('languages', value)} />
    <MultiSelect label="Interests" options={interestOptions} selected={draft.interests} onChange={(value) => change('interests', value)} />
    {error && <p className="form-error">{error}</p>}
    <div className="form-actions"><button className="button button-quiet" type="button" onClick={onCancel}>Cancel</button><button className="button button-primary" type="submit"><Check size={16} /> Save changes</button></div>
  </form>
}

function MultiSelect({ label, options, selected, onChange }: { label: string; options: string[]; selected: string[]; onChange: (value: string[]) => void }) {
  return <fieldset className="multi-select"><legend>{label} <span className="optional-label">choose all that apply</span></legend><div className="choice-chips">{options.map((option) => <button type="button" className={`choice-chip ${selected.includes(option) ? 'choice-selected' : ''}`} key={option} onClick={() => onChange(selected.includes(option) ? selected.filter((item) => item !== option) : [...selected, option])}>{selected.includes(option) && <Check size={13} />}{option}</button>)}</div></fieldset>
}

function MyProfilePage({ data, onSave, onReset, onCreateAccount }: { data: AppData; onSave: (profile: Profile) => void; onReset: () => void; onCreateAccount: () => void }) {
  const [editing, setEditing] = useState(false)
  const [previewOpen, setPreviewOpen] = useState(false)
  const profile = data.currentUser
  const completion = profileCompletion(profile)
  const cityUsers = data.users.filter((user) => user.city === profile.city && user.visible && !data.blockedIds.includes(user.id)).length
  return (
    <>
      <PageHeading eyebrow="YOUR STORY" title="My profile" subtitle="A little about you helps the right people find you." action={!editing && <div className="profile-heading-actions"><button className="button button-secondary" onClick={() => setPreviewOpen(true)}>Preview profile</button><button className="button button-primary" onClick={() => setEditing(true)}><Settings2 size={16} /> Edit profile</button></div>} />
      {editing ? <section className="edit-card"><div className="edit-card-heading"><div><span className="eyebrow">PROFILE DETAILS</span><h2>Make it feel like you</h2></div><CloseButton onClick={() => setEditing(false)} label="Cancel editing" /></div><ProfileForm profile={profile} onSave={(updated) => { onSave(updated); setEditing(false) }} onCancel={() => setEditing(false)} /></section> :
      <div className="my-profile-layout">
        <section className="my-profile-main">
          <div className="profile-cover"><span className="cover-orbit cover-orbit-one" /><span className="cover-orbit cover-orbit-two" /><span className="cover-shape">✦</span></div>
          <div className="profile-summary-card">
            <div className="profile-summary-avatar"><Avatar profile={profile} size="xl" /></div>
            <div className="summary-info"><div className="summary-title"><div><h2>{profile.name}{profile.age ? <span>, {profile.age}</span> : null}</h2><p>{profile.profession || 'Your role'}{profile.company ? ` at ${profile.company}` : ''}</p></div><span className={`status-pill ${profile.visible ? 'status-connected' : 'status-pending'}`}><span className={profile.visible ? 'green-dot' : ''} /> {profile.visible ? 'Visible' : 'Hidden'}</span></div><div className="summary-location"><MapPin size={15} /> {profile.locality ? `${profile.locality}, ` : ''}{profile.city} <span>·</span> From {profile.hometown || '—'}</div><p className="profile-bio">{profile.bio || 'Add a short introduction to help your future friends get to know you.'}</p><div className="summary-stats"><span><Users size={15} /> {connectionsIds(data).size} connections</span><span><MapPin size={15} /> {cityUsers} people nearby</span></div></div>
          </div>
          <div className="profile-details-card">
            <div className="detail-block"><span className="detail-icon"><GraduationCap size={17} /></span><div><small>EDUCATION</small><strong>{profile.college || 'Add your college'}</strong><span>{profile.school || 'Add your school'}{profile.graduationYear ? ` · Class of ${profile.graduationYear}` : ''}</span></div></div>
            <div className="detail-block"><span className="detail-icon"><BriefcaseBusiness size={17} /></span><div><small>WORK</small><strong>{profile.company || 'Add your company'}</strong><span>{profile.profession || 'Add your profession'}{profile.previousCompany ? ` · Previously ${profile.previousCompany}` : ''}</span></div></div>
            <div className="detail-block detail-full"><span className="detail-icon"><Languages size={17} /></span><div><small>LANGUAGES</small><div className="tag-row">{profile.languages.map((language) => <span className="tag tag-neutral" key={language}>{language}</span>)}</div></div></div>
            <div className="detail-block detail-full"><span className="detail-icon"><Heart size={17} /></span><div><small>THINGS I LOVE</small><div className="tag-row">{profile.interests.map((interest) => <span className="tag tag-interest" key={interest}>{interest}</span>)}</div></div></div>
          </div>
        </section>
        <aside className="profile-sidebar">
          <section className="completion-card"><div className="completion-title"><div><span className="eyebrow">YOUR PROFILE</span><strong>{completion}% complete</strong></div><span className="completion-spark"><Sparkles size={18} /></span></div><div className="progress-track"><span style={{ width: `${completion}%` }} /></div><p>A thoughtful profile helps people find more reasons to say hello.</p><button className="text-link" onClick={() => setEditing(true)}>Complete your profile <ArrowRight size={14} /></button></section>
          <section className="privacy-card"><div className="privacy-card-icon"><ShieldCheck size={18} /></div><h3>Your privacy, your way</h3><p>You’re in control of who can discover your profile and what you share.</p><button className="privacy-toggle-row" aria-pressed={profile.visible} onClick={() => onSave({ ...profile, visible: !profile.visible })}><span>Profile visibility <small className="visibility-state">{profile.visible ? 'Visible' : 'Hidden'}</small></span><span className={`switch ${profile.visible ? 'switch-on' : ''}`}><i /></span></button><div className="privacy-controls"><p>{profile.visible ? 'Your profile is visible to people who match your discovery filters.' : 'Your profile is hidden from discovery. You can still chat with connections.'}</p><span className="privacy-radius">Discovery radius: <strong>{profile.radius} km</strong><button className="text-link" onClick={() => setEditing(true)}>Change</button></span></div></section>
          <section className="settings-card"><span className="settings-icon"><Settings2 size={16} /></span><div><strong>Demo settings</strong><small>Try another sign-up or start fresh.</small></div><button className="text-link" onClick={onCreateAccount}>New account</button><button className="reset-demo-button" onClick={onReset}>Reset demo data</button></section>
        </aside>
      </div>}
      {previewOpen && <ProfileModal profile={profile} data={data} previewOnly onClose={() => setPreviewOpen(false)} />}
    </>
  )
}

function ProfileModal({ profile, data, onClose, onConnect, onMessage, onBlock, onReport, previewOnly = false }: {
  profile: Profile; data: AppData; onClose: () => void; onConnect?: (profile: Profile) => void; onMessage?: (profile: Profile) => void; onBlock?: () => void; onReport?: () => void; previewOnly?: boolean
}) {
  const [menuOpen, setMenuOpen] = useState(false)
  const shared = sharedDetails(data.currentUser, profile)
  const connected = isConnected(data, profile.id)
  const request = pendingRequest(data, profile.id)
  return <div className="modal-backdrop" onMouseDown={(event) => event.target === event.currentTarget && onClose()}><section className="profile-modal" role="dialog" aria-modal="true" aria-label={`${profile.name}'s profile`}>
    <div className="modal-cover"><img src={profile.avatar} alt="" /><CloseButton onClick={onClose} />{!previewOnly && <div className="profile-modal-menu"><button className="icon-button" aria-label="More profile options" onClick={() => setMenuOpen(!menuOpen)}><MoreHorizontal size={20} /></button>{menuOpen && <div className="dropdown-menu"><button onClick={() => { onReport?.(); setMenuOpen(false) }}>Report profile</button><button className="danger-text" onClick={onBlock}>Block this person</button></div>}</div>}</div>
    <div className="modal-content">{previewOnly && <span className="eyebrow preview-label">PROFILE PREVIEW · HOW OTHERS SEE YOU</span>}<div className="modal-profile-heading"><Avatar profile={profile} size="lg" /><div><h2>{profile.name}{profile.age ? <span>, {profile.age}</span> : null}</h2><p>{profile.profession}{profile.company ? ` at ${profile.company}` : ''}</p></div></div>
      <div className="modal-location"><MapPin size={15} /> {profile.locality}, {profile.city}{profile.city === data.currentUser.city && profile.distance > 0 ? ` · ${profile.distance} km away` : ''}</div>
      <p className="modal-bio">{profile.bio}</p>
      <div className="modal-facts"><div><GraduationCap size={16} /><span><small>COLLEGE</small><strong>{profile.college || 'Not shared'}</strong><small>{profile.school || ''}{profile.graduationYear ? ` · ${profile.graduationYear}` : ''}</small></span></div><div><BriefcaseBusiness size={16} /><span><small>WORK</small><strong>{profile.company || profile.profession || 'Not shared'}</strong><small>{profile.profession}</small></span></div><div><Home size={16} /><span><small>HOMETOWN</small><strong>{profile.hometown || 'Not shared'}</strong></span></div></div>
      <div className="modal-tag-section"><strong><Languages size={15} /> Languages</strong><div className="tag-row">{profile.languages.map((language) => <span className="tag tag-neutral" key={language}>{language}</span>)}</div></div>
      <div className="modal-tag-section"><strong><Heart size={15} /> Into</strong><div className="tag-row">{profile.interests.map((interest) => <span className="tag tag-interest" key={interest}>{interest}</span>)}</div></div>
      <section className="common-box"><div className="common-heading"><span><Sparkles size={15} /> WHAT YOU HAVE IN COMMON</span><strong>{shared.length}</strong></div>{shared.length ? <ul>{shared.slice(0, 5).map((item) => <li key={item}><span className="common-check"><Check size={12} /></span>{item}</li>)}</ul> : <p>Get to know each other — your next shared interest could be a conversation away.</p>}</section>
      {!previewOnly && <div className="modal-actions">{connected ? <button className="button button-primary" onClick={() => onMessage?.(profile)}><MessageCircle size={16} /> Message {profile.name.split(' ')[0]}</button> : <button className="button button-primary" disabled={Boolean(request && request.fromId === data.currentUser.id)} onClick={() => onConnect?.(profile)}>{request && request.fromId === data.currentUser.id ? <><Check size={16} /> Request sent</> : request ? <><Check size={16} /> Accept request</> : <><Plus size={16} /> Send connection request</>}</button>}<span className="privacy-assurance"><ShieldCheck size={14} /> Exact locations are never shared</span></div>}
    </div>
  </section></div>
}

function IntroRequestModal({ profile, currentUser, requestsLeft, onClose, onSend }: {
  profile: Profile; currentUser: Profile; requestsLeft: number; onClose: () => void; onSend: (note: string) => void
}) {
  const [note, setNote] = useState('')
  const [error, setError] = useState('')
  const firstName = profile.name.split(' ')[0]
  const starters = [
    currentUser.college && currentUser.college === profile.college
      ? `Hey ${firstName}! Saw we both went to ${profile.college} — would love to connect.`
      : `Hey ${firstName}! I'm around ${currentUser.locality || currentUser.city} and building a small circle here.`,
    currentUser.hometown && currentUser.hometown === profile.hometown
      ? `Hi ${firstName}! Always nice to meet someone else from ${profile.hometown}.`
      : `Hi ${firstName}! Any favourite weekend spots or tips around ${profile.locality || profile.city}?`,
    `Hey ${firstName}! Would love to chat and maybe grab chai sometime.`,
  ]
  function submit(event: FormEvent) {
    event.preventDefault()
    if (note.trim().length < 8) { setError('Add a short intro (at least a few words) before sending.'); return }
    onSend(note.trim())
  }
  return (
    <div className="modal-backdrop" onMouseDown={(event) => event.target === event.currentTarget && onClose()}>
      <section className="intro-modal" role="dialog" aria-modal="true" aria-label={`Send intro to ${profile.name}`}>
        <div className="intro-modal-head">
          <div className="intro-modal-person"><Avatar profile={profile} size="md" /><div><h3>Say hello to {firstName}</h3><span>{requestsLeft} of {DAILY_REQUEST_LIMIT} requests left today</span></div></div>
          <CloseButton onClick={onClose} />
        </div>
        <p className="intro-modal-sub">A short, friendly intro helps reduce spam and gets more replies.</p>
        <div className="intro-starters">{starters.map((starter) => <button key={starter} type="button" className="intro-starter-chip" onClick={() => { setNote(starter); setError('') }}>{starter}</button>)}</div>
        <form onSubmit={submit}>
          <textarea rows={3} maxLength={200} value={note} onChange={(event) => { setNote(event.target.value); setError('') }} placeholder={`Write a short note to ${firstName}...`} />
          <div className="intro-meta"><span>{note.length}/200</span><span>Daily cap keeps inboxes calm</span></div>
          {error && <p className="form-error">{error}</p>}
          <div className="form-actions"><button type="button" className="button button-quiet" onClick={onClose}>Cancel</button><button type="submit" className="button button-primary"><Send size={15} /> Send request</button></div>
        </form>
      </section>
    </div>
  )
}

function RegistrationPage({ onComplete, onBack }: { onComplete: (profile: Profile) => void; onBack: () => void }) {
  const [step, setStep] = useState(1)
  const [fields, setFields] = useState({ name: '', email: '', password: '', city: 'Hyderabad', age: '', locality: 'Kondapur', college: '', company: '', bio: '', avatar: '' })
  const [languages, setLanguages] = useState<string[]>(['English'])
  const [interests, setInterests] = useState<string[]>([])
  const [error, setError] = useState('')
  function update(key: keyof typeof fields, value: string) { setFields((current) => ({ ...current, [key]: value })) }
  function continueRegistration(event: FormEvent) {
    event.preventDefault()
    if (step === 1) {
      if (!fields.name.trim() || !fields.email.includes('@') || fields.password.length < 6 || !fields.city.trim()) { setError('Add your name, a valid email, city and a password with at least 6 characters.'); return }
      setError('')
      setStep(2)
      return
    }
    const newProfile: Profile = {
      id: `member-${makeId()}`, name: fields.name.trim(), email: fields.email.trim(), age: fields.age ? Number(fields.age) : undefined,
      gender: '', bio: fields.bio.trim(), city: fields.city.trim(), locality: fields.locality.trim(), hometown: '', radius: 10,
      school: '', college: fields.college.trim(), graduationYear: '', company: fields.company.trim(), previousCompany: '',
      profession: '', languages, interests, avatar: fields.avatar || `https://api.dicebear.com/9.x/initials/svg?seed=${encodeURIComponent(fields.name)}`,
      joinedAt: new Date().toISOString(), distance: 0, visible: true,
    }
    onComplete(newProfile)
  }
  return <div className="onboarding-shell">
    <div className="onboarding-top"><div className="brand"><span className="brand-mark"><span /><span /><span /></span><span className="brand-name">mitra<span>circle</span></span></div><button className="text-link" onClick={onBack}><ArrowLeft size={15} /> Back to your circle</button></div>
    <div className="onboarding-content">
      <div className="onboarding-aside"><span className="eyebrow eyebrow-light">A LITTLE MORE CONNECTED</span><h1>Find your people.<br />Build your circle.</h1><p>Good friendships often start with the things we already share.</p><div className="onboarding-quote"><span>“</span><strong>Somewhere, someone is looking for exactly the kind of friend you are.</strong><small>— A little reminder from us</small></div><div className="onboarding-dots"><i /><i /><i /></div></div>
      <div className="onboarding-form-card"><div className="onboarding-progress"><span>STEP {step} OF 2</span><div className="progress-track"><span style={{ width: step === 1 ? '50%' : '100%' }} /></div></div>
        <h2>{step === 1 ? 'Let’s get you started' : 'Make it feel like you'}</h2><p>{step === 1 ? 'Create your account. It only takes a moment.' : 'A few details help people find something in common.'}</p>
        <form onSubmit={continueRegistration} noValidate>
          {step === 1 ? <div className="signup-fields"><label>Your name<input autoFocus value={fields.name} onChange={(event) => update('name', event.target.value)} placeholder="e.g. Ayush Nemmaniwar" /></label><label>Email address<input type="email" value={fields.email} onChange={(event) => update('email', event.target.value)} placeholder="you@example.com" /></label><label>Create a password<input type="password" value={fields.password} onChange={(event) => update('password', event.target.value)} placeholder="At least 6 characters" /></label><div className="signup-row"><label>Current city<input value={fields.city} onChange={(event) => update('city', event.target.value)} /></label><label>Age <span className="optional-label">optional</span><input type="number" min="18" max="100" value={fields.age} onChange={(event) => update('age', event.target.value)} placeholder="25" /></label></div></div> :
            <div className="signup-fields"><div className="signup-row"><label>Current locality<input value={fields.locality} onChange={(event) => update('locality', event.target.value)} placeholder="e.g. Kondapur" /></label><label>College <span className="optional-label">optional</span><input value={fields.college} onChange={(event) => update('college', event.target.value)} placeholder="Your college" /></label></div><label>Current company <span className="optional-label">optional</span><input value={fields.company} onChange={(event) => update('company', event.target.value)} placeholder="Where you work" /></label><label>Profile photo URL <span className="optional-label">optional</span><input value={fields.avatar} onChange={(event) => update('avatar', event.target.value)} placeholder="Paste an image URL" /></label><label>A little about you <span className="optional-label">optional</span><textarea rows={2} value={fields.bio} onChange={(event) => update('bio', event.target.value)} placeholder="A short intro for your future friends" /></label><MultiSelect label="Languages" options={languageOptions} selected={languages} onChange={setLanguages} /><MultiSelect label="Interests" options={interestOptions} selected={interests} onChange={setInterests} /></div>}
          {error && <p className="form-error">{error}</p>}
          <div className="signup-actions">{step === 2 && <button className="button button-quiet" type="button" onClick={() => { setStep(1); setError('') }}>Back</button>}<button className="button button-primary signup-continue" type="submit">{step === 1 ? <>Continue <ArrowRight size={16} /></> : <>Find my circle <Sparkles size={16} /></>}</button></div>
          {step === 1 && <div className="signup-demo-note"><ShieldCheck size={14} /> This is a prototype — no real account is created.</div>}
        </form>
      </div>
    </div>
  </div>
}

export default App
