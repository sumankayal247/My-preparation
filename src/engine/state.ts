// App state transitions. Pure: (state, input) -> new state. No React, no storage.
import type { AppState, Attempt, Card, Confidence, Outcome, ScheduledCheck, SessionStats } from '../types'
import { QUESTION_TYPES, TEACHING_TYPES } from '../types'
import { CONFIG } from './config'
import { applyResult, markIntroduced, newConcept } from './concepts'
import type { Content } from './content'
import { selectFocused, selectNext, type Focus, type Selection } from './selector'
import { randInt, type Rng } from './time'

export const STATE_VERSION = 1

export function newSession(now: number): SessionStats {
  return { id: `s${now.toString(36)}`, startedAt: now, cardsSeen: 0, attempted: 0, correct: 0, incorrect: 0, guessed: 0, unsure: 0, timeouts: 0, skipped: 0 }
}

export function initState(now: number): AppState {
  return {
    version: STATE_VERSION,
    settings: { examDate: '2026-12-30', checkpointEvery: CONFIG.checkpointDefault, timerOn: true, reducedMotion: false, sound: false, includeUnverified: true },
    cards: {}, concepts: {}, attempts: [], scheduled: [], bookmarks: [], flagged: [],
    feed: { history: [], pos: -1, counter: 0, lastCheckpointAt: 0, lastInjectedAt: -10 },
    session: newSession(now), paused: false,
  }
}

const blankCard = () => ({ exposures: 0, attempts: 0, correct: 0, incorrect: 0, guessed: 0, unsure: 0, timeouts: 0, skipped: 0 })

function schedule(s: AppState, e: Omit<ScheduledCheck, 'id'>): AppState {
  const keep = s.scheduled.filter((x) => !(x.conceptId === e.conceptId && x.kind === e.kind))
  const sched = [...keep, { ...e, id: `${e.kind}:${e.conceptId}:${e.dueAtIndex}` }]
  return { ...s, scheduled: sched.slice(-80) }
}

export function currentEntry(s: AppState) {
  return s.feed.history[s.feed.pos]
}

/** Serve a brand-new card at the end of the feed. */
export function serveNew(s: AppState, content: Content, now: number, rng: Rng, focus?: Focus | null, forced?: Selection | null): AppState {
  const sel = (forced && content.byId.has(forced.cardId) ? forced : null) ?? (focus && selectFocused(s, content, focus, now, rng)) ?? selectNext(s, content, now, rng)
  const card = content.byId.get(sel.cardId)!
  const counter = s.feed.counter + 1
  let next: AppState = { ...s }
  const serial = counter
  const history = [...s.feed.history, { serial, cardId: card.id, pool: sel.pool, reason: sel.reason }]
  let pos = history.length - 1
  while (history.length > CONFIG.historyLimit) {
    history.shift()
    pos--
  }
  const cprog = { ...blankCard(), ...next.cards[card.id] }
  cprog.exposures++
  cprog.lastSeenAt = now
  next.cards = { ...next.cards, [card.id]: cprog }
  next.feed = { ...s.feed, history, pos, counter, lastInjectedAt: sel.pool === 'scheduled' ? counter : s.feed.lastInjectedAt }
  next.session = { ...s.session, cardsSeen: s.session.cardsSeen + 1 }
  // Served scheduled item is consumed.
  if (sel.pool === 'scheduled') {
    const concept = card.conceptIds.find((k) => s.scheduled.some((x) => x.conceptId === k && x.dueAtIndex <= s.feed.counter))
    next.scheduled = s.scheduled.filter((x) => !(x.conceptId === concept && x.dueAtIndex <= s.feed.counter && (TEACHING_TYPES.includes(card.type) ? x.kind === 'reteach' : x.kind === 'test')))
  }
  // Questions that were served also consume their pending test entries (they are the check).
  if (QUESTION_TYPES.includes(card.type)) next.scheduled = next.scheduled.filter((x) => !(x.kind === 'test' && card.conceptIds.includes(x.conceptId) && x.dueAtIndex <= counter))
  // Teaching exposure: introduced (never mastered) + schedule the retrieval check.
  if (TEACHING_TYPES.includes(card.type)) {
    const concepts = { ...next.concepts }
    for (const k of card.conceptIds) concepts[k] = markIntroduced(concepts[k] ?? newConcept())
    next.concepts = concepts
    for (const k of card.conceptIds) {
      const hasTest = (content.questionsByConcept.get(k) ?? []).length > 0
      const pending = next.scheduled.some((x) => x.conceptId === k && x.kind === 'test')
      if (hasTest && !pending) {
        next = schedule(next, { conceptId: k, kind: 'test', dueAtIndex: counter + randInt(rng, CONFIG.firstCheckGap.min, CONFIG.firstCheckGap.max), origin: card.id, reason: `Check: you were taught “${card.title ?? card.prompt.slice(0, 40)}”` })
      }
    }
  }
  // A question that is merely served is not teaching: concept state changes only when it is answered.
  return next
}

export function atEnd(s: AppState) {
  return s.feed.pos >= s.feed.history.length - 1
}

export function isAnswered(s: AppState): boolean {
  return !!currentEntry(s)?.result
}

/** Moving on from an unanswered question records a skip (unassessed). */
function skipIfUnanswered(s: AppState, content: Content, now: number): AppState {
  const e = currentEntry(s)
  if (!e || e.result) return s
  const card = content.byId.get(e.cardId)
  if (!card || !QUESTION_TYPES.includes(card.type)) return s
  return recordAttempt(s, content, { outcome: 'skipped', durationMs: 0 }, now, () => 0.5)
}

export function goNext(s: AppState, content: Content, now: number, rng: Rng, focus?: Focus | null, forced?: Selection | null): AppState {
  let n = skipIfUnanswered(s, content, now)
  if (!atEnd(n)) return { ...n, feed: { ...n.feed, pos: n.feed.pos + 1 } }
  n = serveNew(n, content, now, rng, focus, forced)
  return n
}

export function goPrev(s: AppState): AppState {
  if (s.feed.pos <= 0) return s
  return { ...s, feed: { ...s.feed, pos: s.feed.pos - 1 } }
}

export interface AnswerInput {
  outcome: Outcome
  confidence?: Confidence
  selectedOptionId?: string
  orderAnswer?: string[]
  durationMs: number
  shown?: string[]
}

/** Record an answer (or timeout/skip) for the card on screen. Updates card, concept, session and schedules follow-ups. */
export function recordAttempt(s: AppState, content: Content, a: AnswerInput, now: number, rng: Rng): AppState {
  const entry = currentEntry(s)
  if (!entry) return s
  const card = content.byId.get(entry.cardId)
  if (!card) return s
  const topic = content.topicById.get(card.topicId)
  const attempt: Attempt = {
    at: now, cardId: card.id, conceptIds: card.conceptIds, topicId: card.topicId, subjectId: card.subjectId,
    outcome: a.outcome, confidence: a.confidence, selectedOptionId: a.selectedOptionId, durationMs: a.durationMs,
    sessionId: s.session.id, cardType: card.type,
    recall: card.type === 'recall' && a.outcome !== 'skipped' ? (a.outcome === 'correct' ? (a.confidence === 'sure' ? 'remembered' : 'partly') : 'forgotten') : undefined,
  }
  const cprog = { ...blankCard(), ...s.cards[card.id] }
  const sess = { ...s.session }
  if (a.outcome === 'skipped') {
    cprog.skipped++
    sess.skipped++
  } else {
    cprog.attempts++
    cprog.lastAttemptAt = now
    sess.attempted++
    if (a.outcome === 'correct') {
      cprog.correct++
      sess.correct++
      if (a.confidence === 'guessed') (cprog.guessed++, sess.guessed++)
      if (a.confidence === 'unsure') (cprog.unsure++, sess.unsure++)
    } else if (a.outcome === 'timeout') {
      cprog.timeouts++
      sess.timeouts++
    } else {
      cprog.incorrect++
      sess.incorrect++
    }
  }
  let next: AppState = { ...s, session: sess, cards: { ...s.cards, [card.id]: cprog } }
  if (a.outcome === 'skipped') {
    // Unassessed, not wrong: just make sure the concept gets asked again later.
    for (const k of card.conceptIds) {
      if (!next.scheduled.some((x) => x.conceptId === k && x.kind === 'test') && (next.concepts[k]?.attempts ?? 0) === 0) next = schedule(next, { conceptId: k, kind: 'test', dueAtIndex: s.feed.counter + 10, origin: card.id, reason: 'You skipped this earlier: still unassessed' })
    }
  }
  const history = [...s.feed.history]
  history[s.feed.pos] = { ...entry, result: { outcome: a.outcome, confidence: a.confidence, selectedOptionId: a.selectedOptionId, orderAnswer: a.orderAnswer }, shown: a.shown ?? entry.shown }
  next.feed = { ...s.feed, history }
  next.attempts = [...s.attempts, attempt].slice(-CONFIG.attemptLimit)
  if (a.outcome === 'skipped') return next

  const concepts = { ...next.concepts }
  for (const k of card.conceptIds) concepts[k] = applyResult(concepts[k] ?? newConcept(), { outcome: a.outcome, confidence: a.confidence, cardId: card.id, now }, s.settings.examDate)
  next.concepts = concepts
  void topic

  const counter = s.feed.counter
  for (const k of card.conceptIds) {
    const cp = concepts[k]
    const hasTeach = (content.teachingByConcept.get(k) ?? []).length > 0
    if (a.outcome !== 'correct') {
      // Wrong / timeout: re-teach from another angle, then a different question.
      if (hasTeach) next = schedule(next, { conceptId: k, kind: 'reteach', dueAtIndex: counter + randInt(rng, CONFIG.reteachGap.min, CONFIG.reteachGap.max), origin: card.id, reason: 'Re-teach: you missed this' })
      const gap = hasTeach ? CONFIG.repairGap.max + 1 : randInt(rng, CONFIG.repairGap.min, CONFIG.repairGap.max)
      next = schedule(next, { conceptId: k, kind: 'test', dueAtIndex: counter + gap, origin: card.id, reason: a.outcome === 'timeout' ? 'Repair: you timed out' : 'Repair: you missed this' })
    } else if (a.confidence !== 'sure') {
      next = schedule(next, { conceptId: k, kind: 'test', dueAtIndex: counter + randInt(rng, CONFIG.shakyGap.min, CONFIG.shakyGap.max), origin: card.id, reason: 'Review: correct, but not confident' })
    } else if (cp.streak === 1 && (content.questionsByConcept.get(k) ?? []).length > 1) {
      next = schedule(next, { conceptId: k, kind: 'test', dueAtIndex: counter + randInt(rng, CONFIG.firstSuccessInFeedGap.min, CONFIG.firstSuccessInFeedGap.max), origin: card.id, reason: 'Second check after a first success' })
    } else {
      next.scheduled = next.scheduled.filter((x) => !(x.conceptId === k && x.kind === 'test' && x.origin === card.id))
    }
  }
  return next
}

/** Teaching-card self-report. Only exposure/familiarity: never mastery. */
export function setFamiliarity(s: AppState, content: Content, cardId: string, f: 'got-it' | 'unsure' | 'test-later', rng: Rng): AppState {
  const card = content.byId.get(cardId)
  if (!card) return s
  const cprog = { ...blankCard(), ...s.cards[cardId], familiarity: f }
  let next: AppState = { ...s, cards: { ...s.cards, [cardId]: cprog } }
  if (f !== 'got-it') {
    for (const k of card.conceptIds) {
      const sc = next.scheduled.find((x) => x.conceptId === k && x.kind === 'test')
      const due = s.feed.counter + (f === 'test-later' ? CONFIG.testLaterGap : randInt(rng, CONFIG.testLaterGap, CONFIG.firstCheckGap.min + 1))
      if (!sc || sc.dueAtIndex > due) next = schedule(next, { conceptId: k, kind: 'test', dueAtIndex: due, origin: cardId, reason: 'Check sooner: you asked to be tested' })
    }
  }
  return next
}

export function toggleIn(list: string[], id: string): string[] {
  return list.includes(id) ? list.filter((x) => x !== id) : [...list, id]
}

export function needsCheckpoint(s: AppState): boolean {
  const n = s.settings.checkpointEvery
  return n > 0 && s.feed.counter - s.feed.lastCheckpointAt >= n
}

export function dismissCheckpoint(s: AppState): AppState {
  return { ...s, feed: { ...s.feed, lastCheckpointAt: s.feed.counter } }
}

export function startNewSession(s: AppState, now: number): AppState {
  return { ...s, session: newSession(now), paused: false }
}

export function cardKind(c: Card) {
  return TEACHING_TYPES.includes(c.type) ? 'teach' : 'question'
}
