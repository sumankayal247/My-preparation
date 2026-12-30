import { useCallback, useEffect, useRef, useState } from 'react'
import { content } from '../data'
import { atEnd, currentEntry, dismissCheckpoint, goNext, goPrev, initState, needsCheckpoint, recordAttempt, serveNew, setFamiliarity, startNewSession, toggleIn, type AnswerInput } from '../engine/state'
import type { Focus, Selection } from '../engine/selector'
import { seeded } from '../engine/time'
import { load, reset as resetStorage, save } from '../storage/persist'
import type { AppState, Settings } from '../types'

function boot(): AppState {
  const now = Date.now()
  let s = load(now)
  const r = seeded(now)
  const cur = currentEntry(s)
  if (!cur || !content.byId.has(cur.cardId)) {
    // fresh learner, or the saved card no longer exists in the bank
    s = { ...s, feed: { ...s.feed, history: [], pos: -1 } }
    s = serveNew(s, content, now, r)
  }
  return s
}

export function useStore() {
  const [state, setState] = useState<AppState>(boot)
  const [focus, setFocus] = useState<Focus | null>(null)
  const rng = useRef(seeded(Date.now() ^ 0x9e3779b9))
  const focusRef = useRef<Focus | null>(null)
  focusRef.current = focus

  useEffect(() => {
    save(state)
  }, [state])

  const update = useCallback((fn: (s: AppState) => AppState) => setState((p) => fn(p)), [])

  const next = useCallback((forced?: Selection | null) => update((s) => goNext(s, content, Date.now(), rng.current, focusRef.current, forced)), [update])
  const prev = useCallback(() => update((s) => goPrev(s)), [update])
  const answer = useCallback((a: AnswerInput) => update((s) => recordAttempt(s, content, a, Date.now(), rng.current)), [update])
  const familiar = useCallback((id: string, f: 'got-it' | 'unsure' | 'test-later') => update((s) => setFamiliarity(s, content, id, f, rng.current)), [update])
  const bookmark = useCallback((id: string) => update((s) => ({ ...s, bookmarks: toggleIn(s.bookmarks, id) })), [update])
  const openCard = useCallback((id: string) => {
    if (!content.byId.has(id)) return
    setFocus(null)
    focusRef.current = null
    update((s) => serveNew(s, content, Date.now(), rng.current, null, { cardId: id, pool: 'fallback', reason: 'Opened from saved cards' }))
  }, [update])
  const flag = useCallback((id: string) => update((s) => ({ ...s, flagged: toggleIn(s.flagged, id) })), [update])
  const setSettings = useCallback((p: Partial<Settings>) => update((s) => ({ ...s, settings: { ...s.settings, ...p } })), [update])
  const pause = useCallback((v: boolean) => update((s) => ({ ...s, paused: v })), [update])
  const checkpointDone = useCallback(() => update((s) => dismissCheckpoint(s)), [update])
  const newSession = useCallback(() => update((s) => startNewSession(s, Date.now())), [update])
  const replace = useCallback((s: AppState) => setState(s), [])
  const startFocus = useCallback((f: Focus | null) => {
    setFocus(f)
    focusRef.current = f
    if (f) update((s) => serveNew(s, content, Date.now(), rng.current, f))
  }, [update])
  const resetAll = useCallback(() => {
    resetStorage()
    const now = Date.now()
    setFocus(null)
    setState(serveNew(initState(now), content, now, rng.current))
  }, [])

  return { state, focus, next, prev, answer, familiar, bookmark, openCard, flag, setSettings, pause, checkpointDone, newSession, replace, startFocus, resetAll, showCheckpoint: needsCheckpoint(state) && atEnd(state) && !state.paused }
}
export type Store = ReturnType<typeof useStore>
