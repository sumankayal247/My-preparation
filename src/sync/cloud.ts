// Optional Supabase sync over plain REST (Auth + PostgREST). No SDK; the app works fully offline without it.
// Passwords go straight to Supabase Auth, which stores a salted hash. We never keep the password.
import type { AppState } from '../types'
import { sanitize } from '../storage/persist'
import { compactState } from './merge'

export interface CloudConfig { url: string; anonKey: string }
export interface CloudSession { access_token: string; refresh_token: string; expires_at: number; user: { id: string; email: string; name?: string } }

const CFG = 'ntpc-cloud:config'
const SES = 'ntpc-cloud:session'
const env = import.meta.env as Record<string, string | undefined>

const read = <T,>(k: string): T | null => {
  try {
    const t = localStorage.getItem(k)
    return t ? (JSON.parse(t) as T) : null
  } catch {
    return null
  }
}

/** Public project address (not a secret). The publishable key is pasted by the user in Settings. */
export const DEFAULT_URL = 'https://ejyrnpaygzathgsqhnbv.supabase.co'

export function getConfig(): CloudConfig | null {
  const c = read<CloudConfig>(CFG)
  if (c?.url && c?.anonKey) return c
  if (env.VITE_SUPABASE_URL && env.VITE_SUPABASE_ANON_KEY) return { url: env.VITE_SUPABASE_URL, anonKey: env.VITE_SUPABASE_ANON_KEY }
  return null
}
export function saveConfig(c: CloudConfig) {
  localStorage.setItem(CFG, JSON.stringify({ url: c.url.trim().replace(/\/+$/, ''), anonKey: c.anonKey.trim() }))
}
export const getSession = () => read<CloudSession>(SES)
const saveSession = (s: CloudSession) => localStorage.setItem(SES, JSON.stringify(s))
export function signOut() {
  localStorage.removeItem(SES)
}

function validUrl(u: string) {
  try {
    const x = new URL(u)
    return x.protocol === 'https:' && /\.supabase\.(co|in)$/.test(x.hostname)
  } catch {
    return false
  }
}
export const looksLikeSupabaseUrl = validUrl

async function call(cfg: CloudConfig, path: string, init: RequestInit & { token?: string } = {}) {
  const res = await fetch(cfg.url + path, {
    ...init,
    // New-style publishable keys (sb_publishable_...) are not JWTs: send them as apikey only, never as a Bearer token.
    headers: { apikey: cfg.anonKey, ...(init.token ? { Authorization: `Bearer ${init.token}` } : {}), 'Content-Type': 'application/json', ...(init.headers ?? {}) },
  })
  const text = await res.text()
  let body: any = null
  try { body = text ? JSON.parse(text) : null } catch { body = text }
  if (!res.ok) throw new Error(body?.msg || body?.error_description || body?.message || body?.error || `Request failed (${res.status})`)
  return body
}

function toSession(b: any): CloudSession {
  return { access_token: b.access_token, refresh_token: b.refresh_token, expires_at: b.expires_at ?? Math.floor(Date.now() / 1000) + (b.expires_in ?? 3600), user: { id: b.user.id, email: b.user.email, name: b.user.user_metadata?.display_name } }
}

export async function signUp(cfg: CloudConfig, email: string, password: string, name: string): Promise<{ session?: CloudSession; needsConfirm: boolean }> {
  const b = await call(cfg, '/auth/v1/signup', { method: 'POST', body: JSON.stringify({ email, password, data: { display_name: name } }) })
  if (b?.access_token) {
    const s = toSession(b)
    saveSession(s)
    return { session: s, needsConfirm: false }
  }
  return { needsConfirm: true }
}

export async function signIn(cfg: CloudConfig, email: string, password: string): Promise<CloudSession> {
  const b = await call(cfg, '/auth/v1/token?grant_type=password', { method: 'POST', body: JSON.stringify({ email, password }) })
  const s = toSession(b)
  saveSession(s)
  return s
}

async function fresh(cfg: CloudConfig): Promise<CloudSession | null> {
  const s = getSession()
  if (!s) return null
  if (s.expires_at - 60 > Date.now() / 1000) return s
  try {
    const b = await call(cfg, '/auth/v1/token?grant_type=refresh_token', { method: 'POST', body: JSON.stringify({ refresh_token: s.refresh_token }) })
    const n = toSession(b)
    saveSession(n)
    return n
  } catch {
    signOut()
    return null
  }
}

export async function pull(cfg: CloudConfig, now: number): Promise<{ state: AppState | null; updatedAt?: string }> {
  const s = await fresh(cfg)
  if (!s) throw new Error('Not signed in')
  const rows = await call(cfg, `/rest/v1/user_progress?select=state,updated_at&user_id=eq.${s.user.id}`, { token: s.access_token })
  if (!Array.isArray(rows) || rows.length === 0) return { state: null }
  return { state: sanitize(rows[0].state, now), updatedAt: rows[0].updated_at }
}

export async function push(cfg: CloudConfig, state: AppState): Promise<void> {
  const s = await fresh(cfg)
  if (!s) throw new Error('Not signed in')
  await call(cfg, '/rest/v1/user_progress?on_conflict=user_id', {
    method: 'POST', token: s.access_token,
    headers: { Prefer: 'resolution=merge-duplicates,return=minimal' },
    body: JSON.stringify([{ user_id: s.user.id, display_name: s.user.name ?? null, state: compactState(state), updated_at: new Date().toISOString() }]),
  })
}
