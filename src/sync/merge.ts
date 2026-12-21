import { CONFIG } from '../engine/config'
import type { AppState, ConceptProgress } from '../types'

const newer = (a?: ConceptProgress, b?: ConceptProgress): ConceptProgress | undefined => {
  if (!a) return b
  if (!b) return a
  const ta = a.lastAttemptAt ?? 0
  const tb = b.lastAttemptAt ?? 0
  if (ta !== tb) return ta > tb ? a : b
  return b.attempts > a.attempts ? b : a
}

/**
 * Reconcile this device (local) with the cloud copy (remote) without losing either side's answers.
 * Attempts are unioned; per-concept state follows the most recent attempt; the live feed, schedule and
 * settings stay with the device you are holding.
 */
export function mergeStates(local: AppState, remote: AppState): AppState {
  const concepts: AppState['concepts'] = {}
  for (const k of new Set([...Object.keys(local.concepts), ...Object.keys(remote.concepts)])) {
    const m = newer(local.concepts[k], remote.concepts[k])
    if (m) concepts[k] = m
  }
  const cards: AppState['cards'] = {}
  for (const k of new Set([...Object.keys(local.cards), ...Object.keys(remote.cards)])) {
    const a = local.cards[k]
    const b = remote.cards[k]
    cards[k] = !a ? b : !b ? a : b.attempts + b.exposures > a.attempts + a.exposures ? { ...b, familiarity: b.familiarity ?? a.familiarity } : a
  }
  const seen = new Set<string>()
  const attempts = [...local.attempts, ...remote.attempts]
    .filter((x) => {
      const key = `${x.at}|${x.cardId}`
      if (seen.has(key)) return false
      seen.add(key)
      return true
    })
    .sort((x, y) => x.at - y.at)
    .slice(-CONFIG.attemptLimit)
  const union = (x: string[], y: string[]) => [...new Set([...x, ...y])]
  return { ...local, concepts, cards, attempts, bookmarks: union(local.bookmarks, remote.bookmarks), flagged: union(local.flagged, remote.flagged) }
}

/** The smallest useful copy for the cloud: progress and settings, no live feed history or session. */
export function compactState(s: AppState): unknown {
  return {
    version: s.version,
    settings: s.settings,
    cards: s.cards,
    concepts: s.concepts,
    attempts: s.attempts.slice(-800),
    scheduled: [],
    bookmarks: s.bookmarks,
    flagged: s.flagged,
    feed: { history: [], pos: -1, counter: s.feed.counter, lastCheckpointAt: s.feed.counter, lastInjectedAt: -10 },
  }
}
