import { ArrowUpRight, BadgeCheck, BriefcaseBusiness, Check, MapPin, MessageCircle, Plus, Send, Sparkles, X } from 'lucide-react'
import type { AppData, Profile } from './types'
import { initials, isConnected, matchingScore, pendingRequest, sharedDetails } from './utils'

export function Avatar({ profile, size = 'md', online = false }: { profile: Profile; size?: 'sm' | 'md' | 'lg' | 'xl'; online?: boolean }) {
  return (
    <span className={`avatar avatar-${size}`}>
      <img src={profile.avatar} alt={profile.name} onError={(event) => { event.currentTarget.style.display = 'none' }} />
      <span className="avatar-fallback">{initials(profile.name)}</span>
      {online && <span className="online-dot" />}
    </span>
  )
}

export function VerifiedBadge({ profile, showLabel = false }: { profile: Profile; showLabel?: boolean }) {
  if (!profile.verified) return null
  return (
    <span className="verified-badge" title={`Verified via ${profile.verifiedBy || 'email'}`}>
      <BadgeCheck size={13} />
      {showLabel ? `Verified · ${profile.verifiedBy || 'Email'}` : 'Verified'}
    </span>
  )
}

export function ProfileCard({ profile, data, onOpen, onConnect, onMessage, compact = false }: {
  profile: Profile
  data: AppData
  onOpen: (profile: Profile) => void
  onConnect: (profile: Profile) => void
  onMessage?: (profile: Profile) => void
  compact?: boolean
}) {
  const connected = isConnected(data, profile.id)
  const request = pendingRequest(data, profile.id)
  const outgoing = request?.fromId === data.currentUser.id
  const shared = sharedDetails(data.currentUser, profile)
  return (
    <article className={`profile-card ${compact ? 'profile-card-compact' : ''}`}>
      <div className="card-photo" role="button" tabIndex={0} onClick={() => onOpen(profile)} onKeyDown={(event) => event.key === 'Enter' && onOpen(profile)}>
        <img src={profile.avatar} alt="" />
        <span className="photo-badge"><Sparkles size={13} /> {matchingScore(data.currentUser, profile)} in common</span>
        <button className="photo-open" aria-label={`View ${profile.name}`} onClick={(event) => { event.stopPropagation(); onOpen(profile) }}><ArrowUpRight size={17} /></button>
      </div>
      <div className="profile-card-body">
        <div className="profile-card-heading">
          <div>
            <button className="text-button name-button" onClick={() => onOpen(profile)}>{profile.name}{profile.age ? <span>, {profile.age}</span> : null}</button>
            {profile.verified && <span className="verified-inline" title={`Verified via ${profile.verifiedBy || 'email'}`}><BadgeCheck size={13} /></span>}
            <div className="subtle-line"><MapPin size={13} /> {profile.locality}, {profile.city}{profile.city === data.currentUser.city && profile.distance ? ` · ${profile.distance} km` : ''}</div>
          </div>
        </div>
        <div className="card-work"><BriefcaseBusiness size={14} /><span>{profile.company || profile.profession}</span>{profile.college && <><span className="dot-separator">·</span><span>{profile.college}</span></>}</div>
        {!compact && (
          <>
            <div className="tag-row">{profile.languages.slice(0, 3).map((language) => <span className="tag tag-neutral" key={language}>{language}</span>)}</div>
            {shared.length > 0 && <div className="shared-preview"><span className="shared-label">YOU BOTH</span><span>{shared.slice(0, 2).map((item) => item.replace(/^Both |^You both /, '')).join(' · ')}</span></div>}
          </>
        )}
        <div className="card-actions">
          {connected ? (
            <button className="button button-secondary button-small" onClick={() => onMessage?.(profile)}><MessageCircle size={15} /> Message</button>
          ) : (
            <button className={`button ${request && outgoing ? 'button-pending' : 'button-primary'} button-small`} onClick={() => onConnect(profile)} disabled={Boolean(request && outgoing)}>
              {request && outgoing ? <><Check size={15} /> Requested</> : request ? <><Check size={15} /> Accept</> : <><Plus size={15} /> Connect</>}
            </button>
          )}
          <button className="button button-quiet button-small" onClick={() => onOpen(profile)}>View profile</button>
        </div>
      </div>
    </article>
  )
}

export function EmptyState({ icon: Icon = MessageCircle, title, description, action, onAction }: {
  icon?: typeof MessageCircle
  title: string
  description: string
  action?: string
  onAction?: () => void
}) {
  return (
    <div className="empty-state">
      <div className="empty-icon"><Icon size={22} /></div>
      <h3>{title}</h3>
      <p>{description}</p>
      {action && onAction && <button className="button button-secondary button-small" onClick={onAction}>{action}</button>}
    </div>
  )
}

export function ConnectionAction({ label, icon: Icon = Check, onClick, muted = false }: { label: string; icon?: typeof Check; onClick: () => void; muted?: boolean }) {
  return <button className={`button button-small ${muted ? 'button-secondary' : 'button-primary'}`} onClick={onClick}><Icon size={15} />{label}</button>
}

export function SendButton({ disabled }: { disabled: boolean }) {
  return <button className="send-button" type="submit" aria-label="Send message" disabled={disabled}><Send size={17} /></button>
}

export function ProfileAvatarAction({ profile, data, onConnect }: { profile: Profile; data: AppData; onConnect: (profile: Profile) => void }) {
  const request = pendingRequest(data, profile.id)
  const connected = isConnected(data, profile.id)
  if (connected) return <span className="status-pill status-connected"><BadgeCheck size={13} /> Connected</span>
  return <button className="button button-primary button-small" onClick={() => onConnect(profile)}>{request?.fromId === data.currentUser.id ? 'Request sent' : request ? 'Accept request' : 'Connect'}</button>
}

export function CloseButton({ onClick, label = 'Close' }: { onClick: () => void; label?: string }) {
  return <button className="icon-button" aria-label={label} onClick={onClick}><X size={18} /></button>
}
