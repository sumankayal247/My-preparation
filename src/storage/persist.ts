// Versioned local persistence. Malformed or incompatible data never crashes the app.
import type { AppState } from '../types'
import { initState, newSession, STATE_VERSION } from '../engine/state'

export const STORAGE_KEY = 'ntpc-swipe-to-master:state'

type Store = Pick<Storage, 'getItem' | 'setItem' | 'removeItem'>

const isObj = (x: unknown): x is Record<string, unknown> => typeof x === 'object' && x !== null && !Array.isArray(x)

/** Merge a parsed blob over defaults, keeping only fields of the right shape. Returns null if unusable. */
export function sanitize(raw: unknown, now: number): AppState | null {
  if (!isObj(raw) || raw.version !== STATE_VERSION) return null
  const base = initState(now)
  const s = raw as Record<string, any>
  try {
    const settings = { ...base.settings }
    if (isObj(s.settings)) {
      const st = s.settings
      if (typeof st.examDate === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(st.examDate)) settings.examDate = st.examDate
      if (typeof st.checkpointEvery === 'number' && st.checkpointEvery >= 0 && st.checkpointEvery < 200) settings.checkpointEvery = Math.floor(st.checkpointEvery)
      for (const k of ['timerOn', 'reducedMotion', 'sound', 'includeUnverified'] as const) if (typeof st[k] === 'boolean') settings[k] = st[k]
    }
    const feed = { ...base.feed }
    if (isObj(s.feed) && Array.isArray(s.feed.history)) {
      const history = s.feed.history.filter((h: any) => isObj(h) && typeof h.cardId === 'string' && typeof h.serial === 'number')
      feed.history = history
      feed.pos = typeof s.feed.pos === 'number' ? Math.min(Math.max(Math.floor(s.feed.pos), history.length ? 0 : -1), history.length - 1) : history.length - 1
      for (const k of ['counter', 'lastCheckpointAt', 'lastInjectedAt'] as const) if (typeof s.feed[k] === 'number') feed[k] = s.feed[k]
    }
    return {
      version: STATE_VERSION,
      settings,
      cards: isObj(s.cards) ? (s.cards as AppState['cards']) : {},
      concepts: isObj(s.concepts) ? (s.concepts as AppState['concepts']) : {},
      attempts: Array.isArray(s.attempts) ? s.attempts.filter((a: any) => isObj(a) && typeof a.cardId === 'string' && typeof a.at === 'number') : [],
      scheduled: Array.isArray(s.scheduled) ? s.scheduled.filter((x: any) => isObj(x) && typeof x.conceptId === 'string' && typeof x.dueAtIndex === 'number') : [],
      bookmarks: Array.isArray(s.bookmarks) ? s.bookmarks.filter((x: unknown) => typeof x === 'string') : [],
      flagged: Array.isArray(s.flagged) ? s.flagged.filter((x: unknown) => typeof x === 'string') : [],
      feed,
      session: newSession(now), // each app open starts a fresh session; history stays in attempts
      paused: false,
    }
  } catch {
    return null
  }
}

export function load(now: number, store: Store | undefined = safeStore()): AppState {
  if (!store) return initState(now)
  try {
    const txt = store.getItem(STORAGE_KEY)
    if (!txt) return initState(now)
    return sanitize(JSON.parse(txt), now) ?? initState(now)
  } catch {
    return initState(now)
  }
}

export function save(state: AppState, store: Store | undefined = safeStore()): boolean {
  if (!store) return false
  try {
    store.setItem(STORAGE_KEY, JSON.stringify(state))
    return true
  } catch {
    return false
  }
}

export function reset(store: Store | undefined = safeStore()) {
  try {
    store?.removeItem(STORAGE_KEY)
  } catch { /* ignore */ }
}

export function exportJson(state: AppState): string {
  return JSON.stringify({ app: 'ntpc-swipe-to-master', exportedAt: new Date().toISOString(), state }, null, 2)
}

export function importJson(text: string, now: number): AppState | null {
  try {
    const o = JSON.parse(text)
    return sanitize(isObj(o) && 'state' in o ? o.state : o, now)
  } catch {
    return null
  }
}

function safeStore(): Store | undefined {
  try {
    return typeof localStorage === 'undefined' ? undefined : localStorage
  } catch {
    return undefined
  }
}
