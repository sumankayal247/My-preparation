// Chooses the next card. Pure given (state, content, now, rng).
import type { AppState, Card, ConceptProgress } from '../types'

import { CONFIG, PRIORITY_WEIGHTS as W } from './config'
import { QUESTION_TYPES } from '../types'
import { newConcept, repairInfo, STRONG, WEAK } from './concepts'
import type { Content } from './content'
import { conceptPriority, describePriority } from './priority'
import { daysLeft, type Rng } from './time'

export type Pool = 'scheduled' | 'weak' | 'due' | 'new' | 'explore' | 'fallback'
export interface Selection {
  cardId: string
  pool: Pool
  reason: string
}

const cp = (s: AppState, k: string): ConceptProgress => s.concepts[k] ?? newConcept()

/** Initial weights, adapted: deadline mode shrinks "new", a big repair backlog grows "weak". */
export function effectiveWeights(state: AppState, weakConcepts: number, now: number, untouchedShare = 0) {
  const w = { ...CONFIG.pools }
  // Never trap the learner in already-seen topics: a large untouched syllabus lifts exploration.
  w.explore += Math.round(untouchedShare * 30)
  w.new += Math.round(untouchedShare * 20)
  const left = daysLeft(state.settings.examDate, now)
  if (left <= 2) {
    w.new = 5
    w.explore = 5
    w.weak += 10
    w.due += 5
  }
  if (weakConcepts > 12) {
    w.weak += 10
    w.new = Math.max(5, w.new - 10)
  }
  return w
}

function recentIds(state: AppState, n: number): Set<string> {
  return new Set(state.feed.history.slice(-n).map((h) => h.cardId))
}

function eligible(state: AppState, c: Card): boolean {
  if (state.flagged.includes(c.id)) return false
  if (!state.settings.includeUnverified && c.verification === 'needs-review') return false
  return true
}

/** Candidate filter honouring the no-repeat window; relaxes step by step so the feed never dries up. */
function windows(state: AppState): Set<string>[] {
  return [CONFIG.recentCardWindow, ...CONFIG.recentWindowFallbacks].map((n) => recentIds(state, n))
}

function pickWeighted<T extends { score: number }>(items: T[], rng: Rng, top = 4): T | undefined {
  if (!items.length) return undefined
  const sorted = [...items].sort((a, b) => b.score - a.score).slice(0, top)
  const min = Math.min(...sorted.map((x) => x.score))
  const ws = sorted.map((x) => x.score - min + 4)
  let r = rng() * ws.reduce((a, b) => a + b, 0)
  for (let i = 0; i < sorted.length; i++) {
    r -= ws[i]
    if (r <= 0) return sorted[i]
  }
  return sorted[0]
}

/** Variety penalty: subject / topic / type run lengths in the last cards. */
function variety(state: AppState, content: Content, c: Card): number {
  const last = state.feed.history.slice(-CONFIG.maxConsecutiveSameSubject).map((h) => content.byId.get(h.cardId)).filter(Boolean) as Card[]
  let p = 0
  if (last.length === CONFIG.maxConsecutiveSameSubject && last.every((x) => x.subjectId === c.subjectId)) p -= W.sameSubjectPenalty
  const prev = last[last.length - 1]
  if (prev) {
    if (prev.topicId === c.topicId) p -= W.sameTopicPenalty
    if (prev.type === c.type) p -= W.sameTypePenalty
  }
  return p
}

/** Best question for a concept: different from the last one attempted, unseen first, then least recent. */
export function pickQuestion(state: AppState, content: Content, concept: string, rng: Rng, preferNot: string[] = []): Card | undefined {
  const all = (content.questionsByConcept.get(concept) ?? []).filter((c) => eligible(state, c))
  if (!all.length) return undefined
  const lastAttempted = [...state.attempts].reverse().find((a) => a.conceptIds.includes(concept) && a.outcome !== 'skipped')?.cardId
  for (const w of windows(state)) {
    let pool = all.filter((c) => !w.has(c.id))
    const different = pool.filter((c) => c.id !== lastAttempted && !preferNot.includes(c.id))
    if (different.length) pool = different
    else if (lastAttempted && pool.length === 1 && pool[0].id === lastAttempted && w.size > 8) continue // wait a bit before repeating the only question
    if (!pool.length) continue
    const scored = pool.map((c) => {
      const p = state.cards[c.id]
      const seen = (p?.attempts ?? 0) === 0 ? 20 : 0
      const age = p?.lastAttemptAt ? -p.lastAttemptAt / 1e12 : 0
      const typeVar = variety(state, content, c)
      return { c, score: seen + age + typeVar + rng() * 3 }
    })
    return pickWeighted(scored, rng, 3)?.c
  }
  return undefined
}

function pickTeaching(state: AppState, content: Content, concept: string, rng: Rng): Card | undefined {
  const t = (content.teachingByConcept.get(concept) ?? []).filter((c) => eligible(state, c))
  const w = recentIds(state, 3)
  const pool = t.filter((c) => !w.has(c.id))
  if (!pool.length) return undefined
  // prefer a card the learner has not seen, and prefer a different angle (explain) for re-teaching
  const scored = pool.map((c) => ({ c, score: ((state.cards[c.id]?.exposures ?? 0) === 0 ? 10 : 0) + (c.type === 'explain' ? 3 : 0) + rng() }))
  return pickWeighted(scored, rng, 2)?.c
}

export function selectNext(state: AppState, content: Content, now: number, rng: Rng): Selection {
  const counter = state.feed.counter

  // 0. Brand-new learner opens on the Percentage lesson.
  if (counter === 0 && content.byId.has(CONFIG.openingCardId)) {
    return { cardId: CONFIG.openingCardId, pool: 'new', reason: 'Starting point: Percentage is a very-high-priority, quick-scoring topic.' }
  }

  // 1. Scheduled checks (teach-then-test, repair, re-teach). Never twice in a row unless long overdue.
  const due = state.scheduled.filter((s) => s.dueAtIndex <= counter).sort((a, b) => a.dueAtIndex - b.dueAtIndex)
  const justInjected = state.feed.lastInjectedAt === counter
  for (const s of due) {
    if (justInjected && counter - s.dueAtIndex < 10) continue // keep room for new material
    let card: Card | undefined
    if (s.kind === 'reteach') card = pickTeaching(state, content, s.conceptId, rng)
    else card = pickQuestion(state, content, s.conceptId, rng)
    if (card) return { cardId: card.id, pool: 'scheduled', reason: s.reason }
  }

  // 2. Weighted pools with graceful fallback.
  const topics = content.topicById
  const conceptList = content.concepts
  const lists: Record<'weak' | 'due' | 'new' | 'explore', string[]> = { weak: [], due: [], new: [], explore: [] }
  const strong: string[] = []
  for (const k of conceptList) {
    const p = cp(state, k)
    if (WEAK.includes(p.status) || p.recent[p.recent.length - 1] === 'cu') lists.weak.push(k)
    else if (p.introduced && p.attempts === 0) {
      // taught but never tested: wait for its scheduled check; only pick it up here if that entry was lost
      if (!state.scheduled.some((x) => x.conceptId === k && x.kind === 'test')) lists.due.push(k)
    }
    else if (p.attempts > 0 && p.nextReviewAt !== undefined && p.nextReviewAt <= now) lists.due.push(k)
    else if (!p.introduced && p.attempts === 0) lists.new.push(k)
    if (STRONG.includes(p.status)) strong.push(k)
  }
  const touchedTopics = new Set<string>()
  const introducedPerTopic = new Map<string, number>() // spreads new material across topics as a topic gets deep
  for (const k of conceptList) {
    if (!cp(state, k).introduced) continue
    const first = (content.questionsByConcept.get(k) ?? content.teachingByConcept.get(k) ?? [])[0]
    for (const c of content.questionsByConcept.get(k) ?? content.teachingByConcept.get(k) ?? []) touchedTopics.add(c.topicId)
    if (first) introducedPerTopic.set(first.topicId, (introducedPerTopic.get(first.topicId) ?? 0) + 1)
  }

  // Cooldown: a concept shown in the last few cards is left to its scheduled check, not the weak/due pools.
  const cooling = new Set(state.feed.history.slice(-CONFIG.repairGap.min + 1).flatMap((h) => content.byId.get(h.cardId)?.conceptIds ?? []))
  for (const x of state.scheduled) if (x.kind === 'reteach') cooling.add(x.conceptId) // re-teach comes before any new question
  for (const pool of ['weak', 'due'] as const) {
    lists[pool] = lists[pool].filter((k) => !cooling.has(k)) // an empty pool simply falls through to the next one
  }

  const topicOf = (k: string) => {
    const c = (content.teachingByConcept.get(k) ?? content.questionsByConcept.get(k) ?? [])[0]
    return c ? topics.get(c.topicId) : undefined
  }

  const allTopics = new Set(content.cards.map((c) => c.topicId))
  const untouchedShare = allTopics.size ? 1 - [...allTopics].filter((t) => touchedTopics.has(t)).length / allTopics.size : 0
  // Variety: after two teaching cards in a row, open the next new concept with a diagnostic question instead.
  const lastTwo = state.feed.history.slice(-2).map((h) => content.byId.get(h.cardId))
  const twoTeachingInARow = lastTwo.length === 2 && lastTwo.every((c) => c && !QUESTION_TYPES.includes(c.type))
  const w = effectiveWeights(state, lists.weak.length, now, untouchedShare)
  const order: ('weak' | 'due' | 'new' | 'explore')[] = ['weak', 'due', 'new', 'explore']
  const total = order.reduce((a, k) => a + w[k], 0)
  let r = rng() * total
  let first = order[0]
  for (const k of order) {
    r -= w[k]
    if (r <= 0) {
      first = k
      break
    }
  }
  const tryOrder = [first, ...order.filter((k) => k !== first)]

  for (const pool of tryOrder) {
    const sel = pickFromPool(pool)
    if (sel) return sel
  }
  // 3. Everything is inside the no-repeat window: serve the least recently shown card.
  const lastShown = new Map<string, number>()
  state.feed.history.forEach((h, i) => lastShown.set(h.cardId, i))
  const cur = state.feed.history[state.feed.history.length - 1]?.cardId
  const any = content.cards
    .filter((c) => eligible(state, c) && c.id !== cur)
    .sort((a, b) => (lastShown.get(a.id) ?? -1) - (lastShown.get(b.id) ?? -1))[0]
  return { cardId: any?.id ?? content.cards[0].id, pool: 'fallback', reason: 'Fallback: least recently shown card.' }

  function pickFromPool(pool: 'weak' | 'due' | 'new' | 'explore'): Selection | undefined {
    let concepts = lists[pool]
    if (pool === 'explore') {
      // Wider syllabus first: untested concepts in topics the learner has not touched; otherwise maintenance.
      const fresh = lists.new.filter((k) => {
        const t = topicOf(k)
        return t && !touchedTopics.has(t.id)
      })
      concepts = fresh.length ? fresh : strong.length && rng() < 0.6 ? strong : lists.new
    }
    if (pool === 'new' && daysLeft(state.settings.examDate, now) <= 2) {
      concepts = concepts.filter((k) => ['very-high', 'high'].includes(topicOf(k)?.priorityBand ?? ''))
    }
    const scored: { k: string; card: Card; score: number; why: string }[] = []
    for (const k of concepts) {
      const pr = conceptPriority(state.concepts[k], topicOf(k), now)
      const teachFirst = (pool === 'new' || (pool === 'explore' && !strong.includes(k))) && !twoTeachingInARow
      const card = teachFirst ? (pickTeaching(state, content, k, rng) ?? pickQuestion(state, content, k, rng)) : (pickQuestion(state, content, k, rng) ?? pickTeaching(state, content, k, rng))
      if (!card) continue
      const spread = pool === 'new' || pool === 'explore' ? -Math.min(introducedPerTopic.get(card.topicId) ?? 0, 5) * CONFIG.topicSpreadPenalty : 0
      scored.push({ k, card, score: pr.score + variety(state, content, card) + spread + rng() * 2, why: describePriority(pr) })
    }
    const best = pickWeighted(scored, rng, 4)
    if (!best) return undefined
    const label: Record<string, string> = {
      weak: 'Repair: a weak or shaky concept',
      due: 'Spaced review is due',
      new: 'New high-priority learning',
      explore: 'Wider syllabus / maintenance',
    }
    return { cardId: best.card.id, pool, reason: `${label[pool]} (${best.why})` }
  }
}



export interface Focus {
  label: string
  conceptIds: string[]
  /** Repair feed: a concept drops out as soon as it no longer needs repair. */
  repair?: boolean
}

/** Concepts still in play for this focus. */
export function focusConcepts(state: AppState, focus: Focus, now: number): string[] {
  const ids = [...new Set(focus.conceptIds)]
  return focus.repair ? ids.filter((k) => repairInfo(cp(state, k), now)) : ids
}

/**
 * Focused practice (a section, a topic or the repair queue). Never loops on answered questions:
 * unanswered material first, missed questions return now and then, and questions already answered
 * correctly return only once nothing new is left, least recently answered first.
 */
export function selectFocused(state: AppState, content: Content, focus: Focus, now: number, rng: Rng): Selection | undefined {
  const pick = (c: Card | undefined): Selection | undefined => c && { cardId: c.id, pool: 'weak', reason: `Focused practice: ${focus.label}` }
  const history = state.feed.history
  const justShown = recentIds(state, 3)
  const recent = recentIds(state, CONFIG.recentCardWindow)
  const cooling = new Set(history.slice(-CONFIG.repairGap.min + 1).flatMap((h) => content.byId.get(h.cardId)?.conceptIds ?? []))
  // Same variety rule as the mixed feed: after two lessons in a row, ask a question (one already taught, if possible).
  const lastTwo = history.slice(-2).map((h) => content.byId.get(h.cardId))
  const askNow = lastTwo.length === 2 && lastTwo.every((c) => c && !QUESTION_TYPES.includes(c.type))
  const lastAnswer = new Map<string, { at: number; ok: boolean }>()
  for (const a of state.attempts) if (a.outcome !== 'skipped') lastAnswer.set(a.cardId, { at: a.at, ok: a.outcome === 'correct' })

  const fresh: { card: Card; k: string; score: number; taught: boolean }[] = []
  const answered = new Map<string, Card>()
  for (const k of focusConcepts(state, focus, now)) {
    const questions = (content.questionsByConcept.get(k) ?? []).filter((c) => eligible(state, c))
    const first = questions[0] ?? content.teachingByConcept.get(k)?.[0]
    const p = cp(state, k)
    const pr = conceptPriority(state.concepts[k], first && content.topicById.get(first.topicId), now).score
    const lesson = !p.introduced && p.attempts === 0 && !askNow ? pickTeaching(state, content, k, rng) : undefined
    for (const c of questions) if (lastAnswer.has(c.id)) answered.set(c.id, c)
    for (const card of lesson ? [lesson] : questions.filter((c) => !lastAnswer.has(c.id))) {
      if (recent.has(card.id)) continue
      // seen but skipped: let untouched cards go first
      const seen = Math.min(state.cards[card.id]?.exposures ?? 0, 3) * CONFIG.focusSeenPenalty
      fresh.push({ card, k, score: pr - seen + variety(state, content, card) + rng() * 3, taught: p.introduced && p.attempts === 0 })
    }
  }

  const missed = [...answered.values()].filter((c) => !lastAnswer.get(c.id)!.ok && !recent.has(c.id))
  const oldest = (cards: Card[]) => [...cards].sort((a, b) => lastAnswer.get(a.id)!.at - lastAnswer.get(b.id)!.at)[0]
  if (missed.length && !askNow && rng() < CONFIG.focusMissedShare) return pick(oldest(missed))

  const preferred = askNow ? fresh.filter((x) => x.taught) : fresh.filter((x) => !cooling.has(x.k))
  const best = pickWeighted(preferred.length ? preferred : fresh, rng, 4)
  return pick(best?.card ?? oldest([...answered.values()].filter((c) => !justShown.has(c.id))))
}
