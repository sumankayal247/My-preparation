import { describe, expect, it } from 'vitest'
import { initState } from '../engine/state'
import { applyResult, markIntroduced, newConcept } from '../engine/concepts'
import { compactState, mergeStates } from '../sync/merge'

const T = 1_800_000_000_000
const withConcept = (t: number, ok: boolean) => {
  const s = initState(T)
  s.concepts['pct.of'] = applyResult(markIntroduced(newConcept()), { outcome: ok ? 'correct' : 'incorrect', confidence: 'sure', cardId: 'x', now: t }, '2026-12-30')
  s.attempts = [{ at: t, cardId: 'x', conceptIds: ['pct.of'], topicId: 'm-percentage', subjectId: 'maths', outcome: ok ? 'correct' : 'incorrect', durationMs: 1, sessionId: 's', cardType: 'mcq' }]
  return s
}
describe('cloud merge', () => {
  it('keeps both devices’ attempts and the newest concept state', () => {
    const phone = withConcept(T + 1000, false)
    const laptop = withConcept(T + 9000, true)
    const m = mergeStates(phone, laptop)
    expect(m.attempts).toHaveLength(2)
    expect(m.concepts['pct.of'].status).toBe('improving')
  })
  it('is idempotent and never duplicates attempts', () => {
    const a = withConcept(T + 5, true)
    expect(mergeStates(a, a).attempts).toHaveLength(1)
  })
  it('unions bookmarks and flags', () => {
    const a = { ...initState(T), bookmarks: ['a'] }
    const b = { ...initState(T), bookmarks: ['b'], flagged: ['z'] }
    const m = mergeStates(a, b)
    expect(m.bookmarks.sort()).toEqual(['a', 'b'])
    expect(m.flagged).toEqual(['z'])
  })
  it('the cloud copy is minimal: no live feed history, no password, no session', () => {
    const c = JSON.stringify(compactState(withConcept(T, true)))
    expect(c).not.toMatch(/password|access_token/i)
    expect((JSON.parse(c) as { feed: { history: unknown[] } }).feed.history).toEqual([])
  })
})
