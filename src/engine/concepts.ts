// Concept-level learning state transitions. Pure functions: no React, no storage.
import type { ConceptProgress, ConceptStatus, Confidence, Outcome } from '../types'
import { CONFIG } from './config'
import { intervalForStep } from './schedule'

export function newConcept(): ConceptProgress {
  return {
    introduced: false, attempts: 0, correct: 0, incorrect: 0, timeouts: 0,
    guessedOrUnsureCorrect: 0, repeatedMistakes: 0, recent: [], distinctQuestions: [],
    streak: 0, step: 0, status: 'untested',
  }
}

const GUESS = 'Correct, but a guess'

export const WEAK: ConceptStatus[] = ['not-learned', 'needs-repair']
export const STRONG: ConceptStatus[] = ['reliable', 'mastered']

export const STATUS_LABEL: Record<ConceptStatus, string> = {
  untested: 'Untested',
  introduced: 'Introduced',
  'not-learned': 'Not learned yet',
  'needs-repair': 'Needs repair',
  improving: 'Improving',
  reliable: 'Reliable',
  mastered: 'Mastered',
}

/** Teaching card was shown: exposure only. Never raises mastery. */
export function markIntroduced(cp: ConceptProgress): ConceptProgress {
  if (cp.introduced) return cp
  return { ...cp, introduced: true, status: cp.status === 'untested' ? 'introduced' : cp.status }
}

export interface Result {
  outcome: Outcome
  confidence?: Confidence
  cardId: string
  now: number
}

/** Apply one answer to a concept. A skipped card is unassessed and changes nothing. */
export function applyResult(cp: ConceptProgress, r: Result, examDate: string): ConceptProgress {
  if (r.outcome === 'skipped') return cp
  const c: ConceptProgress = {
    ...cp,
    introduced: true,
    attempts: cp.attempts + 1,
    lastAttemptAt: r.now,
    distinctQuestions: cp.distinctQuestions.includes(r.cardId) ? cp.distinctQuestions : [...cp.distinctQuestions, r.cardId],
    recent: [...cp.recent],
  }
  const push = (x: 'c' | 'cu' | 'w' | 't') => {
    c.recent.push(x)
    if (c.recent.length > 8) c.recent.shift()
  }

  if (r.outcome === 'incorrect' || r.outcome === 'timeout') {
    const lastWasFail = cp.recent.length > 0 && ['w', 't'].includes(cp.recent[cp.recent.length - 1])
    const hadFailBefore = cp.incorrect + cp.timeouts > 0
    if (r.outcome === 'timeout') c.timeouts++
    else c.incorrect++
    push(r.outcome === 'timeout' ? 't' : 'w')
    if (lastWasFail || hadFailBefore) c.repeatedMistakes++
    c.streak = 0
    c.step = 0
    c.status = cp.lastSuccessAt || c.repeatedMistakes > 0 ? 'needs-repair' : 'not-learned'
    c.repairReason = r.outcome === 'timeout' ? 'Timed out' : 'Answered incorrectly'
    c.nextReviewAt = r.now // eligible immediately; the feed schedules it a few cards later
    return c
  }

  // correct
  c.correct++
  const confident = r.confidence === 'sure'
  if (!confident) {
    c.guessedOrUnsureCorrect++
    push('cu')
    if (r.confidence === 'guessed') {
      c.streak = 0
      c.step = 0
    } else {
      c.step = Math.max(0, c.step - 1)
    }
    const weakish: ConceptStatus[] = ['untested', 'introduced', 'not-learned', 'needs-repair']
    c.status = weakish.includes(cp.status) ? 'needs-repair' : 'improving'
    c.repairReason = r.confidence === 'guessed' ? GUESS : 'Correct, but unsure'
    c.nextReviewAt = r.now // early review
    if (settled(c)) {
      // Unsure but right twice in a row: off the repair queue, normal spaced review from here.
      c.status = 'improving'
      c.nextReviewAt = r.now + intervalForStep(1, r.now, examDate)
    }
    return c
  }

  push('c')
  c.lastSuccessAt = r.now
  c.firstSuccessAt = cp.firstSuccessAt ?? r.now
  const separate = cp.lastCountedSuccessAt === undefined || r.now - cp.lastCountedSuccessAt >= CONFIG.separateReviewGapMs
  if (separate) {
    c.streak = cp.streak + 1
    c.step = cp.step + 1
    c.lastCountedSuccessAt = r.now
  }
  const span = r.now - (c.firstSuccessAt ?? r.now)
  const distinct = c.distinctQuestions.length
  if (c.streak >= CONFIG.masteredStreak && distinct >= CONFIG.minDistinctQuestionsForReliable && span >= CONFIG.masteredMinSpanMs) c.status = 'mastered'
  else if (c.streak >= CONFIG.reliableStreak && distinct >= CONFIG.minDistinctQuestionsForReliable) c.status = 'reliable'
  else c.status = 'improving'
  c.repairReason = undefined
  c.nextReviewAt = r.now + intervalForStep(c.step, r.now, examDate)
  return c
}

/** Correct twice in a row without full confidence, the latest not a guess: enough to leave the repair queue. */
function settled(cp: ConceptProgress): boolean {
  const last = cp.recent.slice(-2)
  return last.length === 2 && last.every((x) => x === 'cu') && cp.repairReason !== GUESS
}

/** Why is this concept in the repair queue (if it is)? */
export function repairInfo(cp: ConceptProgress, now: number): { reason: string; kind: 'missed' | 'shaky' | 'due' } | null {
  const ok = settled(cp)
  if (!ok && WEAK.includes(cp.status)) return { reason: cp.repairReason ?? 'Not learned yet', kind: 'missed' }
  const last = cp.recent[cp.recent.length - 1]
  if (!ok && last === 'cu') return { reason: cp.repairReason ?? 'Correct but unsure', kind: 'shaky' }
  if (cp.introduced && cp.attempts > 0 && cp.nextReviewAt !== undefined && cp.nextReviewAt <= now) return { reason: 'Review is due', kind: 'due' }
  return null
}
