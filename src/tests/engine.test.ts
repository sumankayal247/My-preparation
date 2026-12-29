import { describe, expect, it } from 'vitest'
import { content } from '../data'
import { CONFIG, DAY, MIN } from '../engine/config'
import { applyResult, markIntroduced, newConcept, repairInfo } from '../engine/concepts'
import { conceptPriority } from '../engine/priority'
import { selectFocused, selectNext } from '../engine/selector'
import { currentEntry, dismissCheckpoint, goNext, initState, needsCheckpoint, recordAttempt, serveNew, setFamiliarity } from '../engine/state'
import { needsRepair, repairQueue } from '../engine/stats'
import { seeded } from '../engine/time'
import type { AppState, Card, Confidence } from '../types'
import { QUESTION_TYPES } from '../types'
import { classifySwipe, isDrag, lockAxis, makeWheel } from '../engine/gestures'
import { importJson, exportJson, load, sanitize, save, STORAGE_KEY } from '../storage/persist'

const T0 = new Date('2026-12-21T09:00:00').getTime()
const EXAM = '2026-12-30'
const rng = () => seeded(7)

function answer(s: AppState, outcome: 'correct' | 'incorrect' | 'timeout', conf: Confidence | undefined, now: number, r = rng()): AppState {
  return recordAttempt(s, content, { outcome, confidence: conf, durationMs: 4000 }, now, r)
}
/** Advance until a question card is on screen; returns state and card. */
function untilQuestion(s: AppState, now: number, r = rng()) {
  for (let i = 0; i < 80; i++) {
    const c = content.byId.get(currentEntry(s)?.cardId ?? '')
    if (c && QUESTION_TYPES.includes(c.type) && !currentEntry(s)!.result) return { s, card: c }
    s = goNext(s, content, now, r)
  }
  throw new Error('no question found')
}
const concept = (s: AppState, k: string) => s.concepts[k]

describe('concept transitions', () => {
  const ex = EXAM
  it('skipping does not count as correct (concept unchanged, skipped counted)', () => {
    let s = serveNew(initState(T0), content, T0, rng())
    s = goNext(s, content, T0, rng()) // opening card is teaching; keep going until a question is skipped
    const { s: q1, card } = untilQuestion(s, T0)
    const before = JSON.stringify(q1.concepts[card.conceptIds[0]])
    const after = goNext(q1, content, T0, rng())
    expect(after.attempts.at(-1)).toMatchObject({ cardId: card.id, outcome: 'skipped' })
    expect(after.session.skipped).toBe(1)
    expect(after.session.correct).toBe(0)
    expect(JSON.stringify(after.concepts[card.conceptIds[0]])).toBe(before)
  })
  it('viewing a fact gives exposure only: introduced, never mastered', () => {
    const s = serveNew(initState(T0), content, T0, rng()) // opening card = percentage formula
    expect(currentEntry(s)!.cardId).toBe('pct-formula')
    expect(concept(s, 'pct.of').status).toBe('introduced')
    expect(concept(s, 'pct.of').attempts).toBe(0)
    const s2 = setFamiliarity(s, content, 'pct-formula', 'got-it', rng())
    expect(concept(s2, 'pct.of').status).toBe('introduced')
  })
  it('a guessed correct answer stays eligible for review', () => {
    const c = applyResult(markIntroduced(newConcept()), { outcome: 'correct', confidence: 'guessed', cardId: 'x', now: T0 }, ex)
    expect(c.status).toBe('needs-repair')
    expect(repairInfo(c, T0)).not.toBeNull()
    const u = applyResult(markIntroduced(newConcept()), { outcome: 'correct', confidence: 'unsure', cardId: 'x', now: T0 }, ex)
    expect(repairInfo(u, T0)).not.toBeNull()
  })
  it('a timeout is recorded separately from an incorrect answer', () => {
    const t = applyResult(newConcept(), { outcome: 'timeout', cardId: 'x', now: T0 }, ex)
    const w = applyResult(newConcept(), { outcome: 'incorrect', cardId: 'x', now: T0 }, ex)
    expect(t.timeouts).toBe(1)
    expect(t.incorrect).toBe(0)
    expect(w.incorrect).toBe(1)
    expect(w.timeouts).toBe(0)
    expect(t.recent).toEqual(['t'])
    expect(t.status).toBe('not-learned')
  })
  it('a wrong answer raises priority', () => {
    const topic = content.topicById.get('m-percentage')
    const base = applyResult(markIntroduced(newConcept()), { outcome: 'correct', confidence: 'sure', cardId: 'a', now: T0 }, ex)
    const wrong = applyResult(base, { outcome: 'incorrect', cardId: 'b', now: T0 + 1000 }, ex)
    expect(conceptPriority(wrong, topic, T0 + 2000).score).toBeGreaterThan(conceptPriority(base, topic, T0 + 2000).score)
    expect(wrong.status).toBe('needs-repair')
  })
  it('one successful answer can never mark a concept mastered or reliable', () => {
    const c = applyResult(markIntroduced(newConcept()), { outcome: 'correct', confidence: 'sure', cardId: 'a', now: T0 }, ex)
    expect(c.status).toBe('improving')
  })
  it('repeated confident recall lowers priority gradually and mastery needs days', () => {
    const topic = content.topicById.get('m-percentage')
    let c = markIntroduced(newConcept())
    const scores: number[] = []
    const ids = ['q1', 'q2', 'q1', 'q2']
    const times = [0, 1 * DAY, 2 * DAY + 1, 3 * DAY + 2]
    const statuses: string[] = []
    for (let i = 0; i < 4; i++) {
      const now = T0 + times[i]
      c = applyResult(c, { outcome: 'correct', confidence: 'sure', cardId: ids[i], now }, ex)
      statuses.push(c.status)
      // evaluate at the moment the next review is due so "due" bonuses are equal
      scores.push(conceptPriority(c, topic, now + 1).score)
    }
    expect(statuses).toEqual(['improving', 'reliable', 'reliable', 'mastered'])
    expect(scores[1]).toBeLessThan(scores[0] + 1)
    expect(scores[3]).toBeLessThan(scores[1])
    // same-sitting successes do not count as separate reviews
    let d = markIntroduced(newConcept())
    for (let i = 0; i < 6; i++) d = applyResult(d, { outcome: 'correct', confidence: 'sure', cardId: ['a', 'b'][i % 2], now: T0 + i * 1000 }, ex)
    expect(d.streak).toBe(1)
    expect(d.status).toBe('improving')
  })
  it('intervals extend with success and stay before the exam', () => {
    let c = markIntroduced(newConcept())
    const gaps: number[] = []
    let now = T0
    for (let i = 0; i < 4; i++) {
      c = applyResult(c, { outcome: 'correct', confidence: 'sure', cardId: 'a', now }, EXAM)
      gaps.push(c.nextReviewAt! - now)
      now = c.nextReviewAt! + CONFIG.separateReviewGapMs
    }
    expect(gaps[0]).toBeGreaterThanOrEqual(10 * MIN)
    for (let i = 1; i < gaps.length; i++) expect(gaps[i]).toBeGreaterThanOrEqual(gaps[i - 1])
    expect(c.nextReviewAt!).toBeLessThan(new Date('2026-12-30T09:00:00').getTime())
  })
})

describe('teach then test', () => {
  it('a teaching card schedules a check 4-8 cards later using a different question', () => {
    const s = serveNew(initState(T0), content, T0, rng())
    const sched = s.scheduled.find((x) => x.conceptId === 'pct.of')!
    expect(sched.kind).toBe('test')
    const gap = sched.dueAtIndex - s.feed.counter
    expect(gap).toBeGreaterThanOrEqual(CONFIG.firstCheckGap.min)
    expect(gap).toBeLessThanOrEqual(CONFIG.firstCheckGap.max)
  })
  it('wrong answer -> re-teach, then a DIFFERENT question of the same concept', () => {
    let s = serveNew(initState(T0), content, T0, rng())
    const r = rng()
    // walk until the percentage check is served
    let first: Card | undefined
    for (let i = 0; i < 20 && !first; i++) {
      s = goNext(s, content, T0, r)
      const c = content.byId.get(currentEntry(s)!.cardId)!
      if (c.conceptIds.includes('pct.of') && QUESTION_TYPES.includes(c.type)) first = c
    }
    expect(first).toBeTruthy()
    s = answer(s, 'incorrect', 'sure', T0 + 5000, r)
    expect(concept(s, 'pct.of').status).toBe('not-learned')
    expect(s.scheduled.some((x) => x.conceptId === 'pct.of' && x.kind === 'reteach')).toBe(true)
    const test = s.scheduled.find((x) => x.conceptId === 'pct.of' && x.kind === 'test')!
    expect(test.dueAtIndex - s.feed.counter).toBeGreaterThanOrEqual(3)
    let next: Card | undefined
    let sawReteach = false
    for (let i = 0; i < 14 && !next; i++) {
      s = goNext(s, content, T0 + 6000, r)
      const c = content.byId.get(currentEntry(s)!.cardId)!
      if (c.conceptIds.includes('pct.of') && !QUESTION_TYPES.includes(c.type)) sawReteach = true
      if (c.conceptIds.includes('pct.of') && QUESTION_TYPES.includes(c.type)) next = c
    }
    expect(sawReteach).toBe(true)
    expect(next).toBeTruthy()
    expect(next!.id).not.toBe(first!.id)
  })
  it('correct but unsure keeps the concept eligible, later confident success improves it gradually', () => {
    let s = serveNew(initState(T0), content, T0, rng())
    const r = rng()
    let now = T0
    const seen: string[] = []
    for (let i = 0; i < 40 && seen.length < 3; i++) {
      s = goNext(s, content, now, r)
      const c = content.byId.get(currentEntry(s)!.cardId)!
      if (c.conceptIds.includes('pct.of') && QUESTION_TYPES.includes(c.type)) {
        const n = seen.length
        now += MIN * (n === 0 ? 1 : 20)
        s = answer(s, 'correct', n === 0 ? 'unsure' : 'sure', now, r)
        seen.push(concept(s, 'pct.of').status)
        if (n === 0) expect(repairInfo(concept(s, 'pct.of'), now)).not.toBeNull()
      }
    }
    expect(seen[0]).toBe('needs-repair')
    expect(seen[1]).toBe('improving')
    expect(seen).not.toContain('mastered')
  })
})

describe('feed behaviour', () => {
  it('never forces an end and does not repeat a card within a short run', () => {
    let s = initState(T0)
    const r = rng()
    const last: string[] = []
    let now = T0
    for (let i = 0; i < 400; i++) {
      s = i === 0 ? serveNew(s, content, now, r) : goNext(s, content, now, r)
      const id = currentEntry(s)!.cardId
      expect(last.slice(-5)).not.toContain(id)
      last.push(id)
      now += 20_000
    }
    expect(s.feed.counter).toBe(400)
    expect(s.feed.history.length).toBeLessThanOrEqual(CONFIG.historyLimit)
  })
  it('keeps going when pools are empty (nothing answered, nothing weak/due)', () => {
    let s = initState(T0)
    const r = rng()
    for (let i = 0; i < 60; i++) s = i === 0 ? serveNew(s, content, T0, r) : goNext(s, content, T0, r)
    expect(s.feed.counter).toBe(60)
  })
  it('untested syllabus areas still receive coverage while repairs run', () => {
    let s = initState(T0)
    const r = seeded(11)
    let now = T0
    for (let i = 0; i < 250; i++) {
      s = i === 0 ? serveNew(s, content, now, r) : goNext(s, content, now, r)
      const e = currentEntry(s)!
      const c = content.byId.get(e.cardId)!
      if (QUESTION_TYPES.includes(c.type) && i % 3 === 0) s = answer(s, 'incorrect', 'sure', now, r) // keep creating repair work
      else if (QUESTION_TYPES.includes(c.type)) s = answer(s, 'correct', 'sure', now, r)
      now += 30_000
    }
    const shown = Object.keys(s.cards).filter((id) => s.cards[id].exposures > 0)
    const topics = new Set(shown.map((id) => content.byId.get(id)!.topicId))
    const withCards = new Set(content.cards.map((c) => c.topicId))
    expect(topics.size).toBeGreaterThanOrEqual(Math.floor(withCards.size * 0.55))
    const subjects = new Set(shown.map((id) => content.byId.get(id)!.subjectId))
    expect(subjects.size).toBe(3)
  })
  it('weak concepts get roughly their configured share and are served more than strong ones', () => {
    let s = initState(T0)
    const r = seeded(3)
    for (let i = 0; i < 30; i++) s = i === 0 ? serveNew(s, content, T0, r) : goNext(s, content, T0, r)
    // make a few concepts weak
    for (const k of ['pl.profit-pct', 'sd.avgspeed', 'cd.shift']) s = { ...s, concepts: { ...s.concepts, [k]: applyResult(markIntroduced(newConcept()), { outcome: 'incorrect', cardId: 'z', now: T0 }, EXAM) } }
    let weak = 0
    const N = 300
    for (let i = 0; i < N; i++) {
      const sel = selectNext({ ...s, scheduled: [], feed: { ...s.feed, history: [] } }, content, T0, r)
      if (['pl.profit-pct', 'sd.avgspeed', 'cd.shift'].some((k) => content.byId.get(sel.cardId)!.conceptIds.includes(k))) weak++
    }
    expect(weak / N).toBeGreaterThan(0.35)
  })
  it('optional checkpoints can be dismissed and never block the feed', () => {
    let s = initState(T0)
    const r = rng()
    for (let i = 0; i < CONFIG.checkpointDefault; i++) s = i === 0 ? serveNew(s, content, T0, r) : goNext(s, content, T0, r)
    expect(needsCheckpoint(s)).toBe(true)
    const d = dismissCheckpoint(s)
    expect(needsCheckpoint(d)).toBe(false)
    expect(goNext(d, content, T0, r).feed.counter).toBe(s.feed.counter + 1)
    expect(needsCheckpoint({ ...s, settings: { ...s.settings, checkpointEvery: 0 } })).toBe(false)
  })
})

describe('persistence', () => {
  const mem = () => {
    const m = new Map<string, string>()
    return { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, v: string) => void m.set(k, v), removeItem: (k: string) => void m.delete(k), m }
  }
  it('progress survives a reload', () => {
    let s = serveNew(initState(T0), content, T0, rng())
    s = goNext(s, content, T0, rng())
    const { s: q, card } = untilQuestion(s, T0)
    const a = answer(q, 'incorrect', 'guessed', T0 + 1000)
    const store = mem()
    save(a, store)
    const b = load(T0 + 99999, store)
    expect(b.attempts).toEqual(a.attempts)
    expect(b.concepts).toEqual(a.concepts)
    expect(b.scheduled).toEqual(a.scheduled)
    expect(b.feed.history.at(-1)?.cardId).toBe(a.feed.history.at(-1)?.cardId)
    expect(b.feed.history.at(-1)?.result?.outcome).toBe('incorrect')
    expect(card).toBeTruthy()
  })
  it('malformed, stale or incompatible data fails safe', () => {
    for (const bad of ['{not json', 'null', '[]', '{"version":999}', '{"version":1,"attempts":"x","feed":5,"settings":7}', '']) {
      const store = mem()
      store.setItem(STORAGE_KEY, bad)
      const s = load(T0, store)
      expect(s.version).toBe(1)
      expect(Array.isArray(s.attempts)).toBe(true)
      expect(s.feed.counter).toBeGreaterThanOrEqual(0)
    }
    expect(sanitize({ version: 1, settings: { examDate: 'bogus', checkpointEvery: -4 } }, T0)!.settings.examDate).toBe('2026-12-30')
  })
  it('export then import round-trips', () => {
    const s = serveNew(initState(T0), content, T0, rng())
    expect(importJson(exportJson(s), T0)!.feed.counter).toBe(s.feed.counter)
    expect(importJson('garbage', T0)).toBeNull()
  })
})

describe('gestures', () => {
  it('small touches never navigate; guarded (unanswered) cards need a deliberate swipe', () => {
    expect(classifySwipe(0, -20, false)).toBe('none')
    expect(classifySwipe(0, -100, false)).toBe('next')
    expect(classifySwipe(0, -100, true)).toBe('none')
    expect(classifySwipe(0, -200, true)).toBe('next')
    expect(classifySwipe(0, 100, false)).toBe('prev')
    expect(classifySwipe(120, -100, false)).toBe('none') // mostly horizontal
  })
  it('a drag is detected so the following click is ignored', () => {
    expect(isDrag(0, 3)).toBe(false)
    expect(isDrag(2, 40)).toBe(true)
  })
  it('wheel needs a deliberate scroll and cools down', () => {
    const w = makeWheel()
    expect(w(10, 0, false)).toBe('none')
    expect(w(100, 10, false)).toBe('next')
    expect(w(200, 100, false)).toBe('none')
    expect(w(200, 2000, false)).toBe('next')
  })
})

describe('axis lock', () => {
  it('only clearly vertical drags are captured; horizontal and diagonal ones stay with the browser', () => {
    expect(lockAxis(3, 6)).toBe('undecided')
    expect(lockAxis(10, -40)).toBe('vertical')
    expect(lockAxis(-40, 10)).toBe('horizontal')
    expect(lockAxis(25, -30)).toBe('horizontal') // a slanted start must not block carousel swipes
    expect(lockAxis(-60, 5)).toBe('horizontal')
  })
})

describe('focused practice', () => {
  const conceptIds = [...new Set(content.cards.filter((c) => c.subjectId === 'maths').flatMap((c) => c.conceptIds))]
  const focus = { label: 'Mathematics', conceptIds }
  const bank = content.cards.filter((c) => c.subjectId === 'maths' && QUESTION_TYPES.includes(c.type)).length

  it.each([1, 0.7, 0.3])('at accuracy %s a correct question never returns while unanswered ones remain', (accuracy) => {
    const r = seeded(5)
    let now = T0
    let s = serveNew(initState(now), content, now, r, focus)
    const correct = new Set<string>()
    const answered = new Set<string>()
    let asked = 0
    for (let i = 0; i < 1500 && answered.size < bank; i++) {
      const c = content.byId.get(currentEntry(s).cardId)!
      expect(c.subjectId).toBe('maths')
      if (QUESTION_TYPES.includes(c.type)) {
        asked++
        expect(correct.has(c.id)).toBe(false)
        const ok = r() < accuracy
        if (ok) correct.add(c.id)
        answered.add(c.id)
        s = answer(s, ok ? 'correct' : 'incorrect', 'sure', now, r)
      }
      now += 30_000
      s = goNext(s, content, now, r, focus)
    }
    expect(answered.size).toBe(bank) // the whole section gets covered
    expect(asked).toBeLessThan(bank * 1.5)
  })

  it('a missed question comes back, but not right away', () => {
    const r = seeded(9)
    let now = T0
    let s = serveNew(initState(now), content, now, r, focus)
    const shownAt = new Map<string, number>()
    let returned = 0
    for (let i = 0; i < 120; i++) {
      const c = content.byId.get(currentEntry(s).cardId)!
      if (QUESTION_TYPES.includes(c.type)) {
        const prev = shownAt.get(c.id)
        if (prev !== undefined) {
          returned++
          expect(i - prev).toBeGreaterThanOrEqual(CONFIG.recentCardWindow)
        }
        shownAt.set(c.id, i)
        s = answer(s, 'incorrect', 'sure', now, r)
      }
      now += 30_000
      s = goNext(s, content, now, r, focus)
    }
    expect(returned).toBeGreaterThan(0)
  })

  it('a very small scope still yields a card once everything in it is answered', () => {
    const small = { label: 'Percentage', conceptIds: [...new Set(content.cards.filter((c) => c.topicId === 'm-percentage').flatMap((c) => c.conceptIds))] }
    const r = seeded(2)
    let s = serveNew(initState(T0), content, T0, r, small)
    for (let i = 0; i < 80; i++) {
      if (QUESTION_TYPES.includes(content.byId.get(currentEntry(s).cardId)!.type)) s = answer(s, 'correct', 'sure', T0 + i * 1000, r)
      expect(selectFocused(s, content, small, T0 + i * 1000, r)).toBeTruthy()
      s = goNext(s, content, T0 + i * 1000, r, small)
    }
  })
})

describe('repair queue updates as you answer', () => {
  type Step = 'wrong' | Confidence
  const after = (steps: Step[]) => steps.reduce((c, x, i) => applyResult(c, x === 'wrong' ? { outcome: 'incorrect', cardId: `q${i}`, now: T0 + i } : { outcome: 'correct', confidence: x, cardId: `q${i}`, now: T0 + i }, EXAM), markIntroduced(newConcept()))
  const listed = (steps: Step[]) => repairInfo(after(steps), T0 + 100) !== null

  it.each<[Step[], boolean]>([
    [['wrong'], true],
    [['wrong', 'sure'], false],
    [['wrong', 'unsure'], true],
    [['wrong', 'unsure', 'unsure'], false],
    [['wrong', 'unsure', 'guessed'], true],
    [['guessed', 'guessed'], true],
    [['wrong', 'sure', 'wrong'], true],
  ])('%j -> listed: %s', (steps, expected) => expect(listed(steps)).toBe(expected))

  it('a concept answered correctly does not come back as repair work when its routine review is due', () => {
    const s: AppState = { ...initState(T0), concepts: { 'pct.of': after(['wrong', 'sure']) } }
    expect(repairQueue(s, content, T0 + 2 * DAY).map((r) => r.kind)).toEqual(['due'])
    expect(needsRepair(s, content, T0 + 2 * DAY)).toEqual([])
  })

  it('the repair feed drops a concept once it is fixed, then ends', () => {
    const ids = [...new Set(content.cards.filter((c) => c.topicId === 'm-percentage' && QUESTION_TYPES.includes(c.type)).flatMap((c) => c.conceptIds))]
    let s: AppState = { ...initState(T0), concepts: Object.fromEntries(ids.map((k) => [k, after(['wrong'])])) }
    const focus = { label: 'Repair queue', conceptIds: ids, repair: true }
    const r = rng()
    s = serveNew(s, content, T0 + 1000, r, focus)
    for (let i = 0; i < 40 && needsRepair(s, content, T0 + 1000).length; i++) {
      const c = content.byId.get(currentEntry(s).cardId)!
      if (QUESTION_TYPES.includes(c.type)) s = answer(s, 'correct', 'sure', T0 + 1000, r)
      s = goNext(s, content, T0 + 1000, r, focus)
    }
    expect(needsRepair(s, content, T0 + 1000)).toEqual([])
    expect(selectFocused(s, content, focus, T0 + 1000, r)).toBeUndefined()
  })
})
