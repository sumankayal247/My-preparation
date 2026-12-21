import type { Card, ConceptProgress, Topic } from '../types'
import { DAY, PRIORITY_WEIGHTS as W } from './config'
import { WEAK } from './concepts'

export interface Priority {
  score: number
  parts: Record<string, number>
}

/** Explainable concept priority. Exam priority (topic band) and personal weakness are separate parts. */
export function conceptPriority(cp: ConceptProgress | undefined, topic: Topic | undefined, now: number): Priority {
  const parts: Record<string, number> = {}
  if (topic) {
    parts.examBand = W.examBand[topic.priorityBand] ?? 0
    if (topic.speed === 'quick') parts.quickScoring = W.quickScoring
  }
  if (!cp || cp.attempts === 0) {
    parts[cp?.introduced ? 'notYetAttempted' : 'untestedCoverage'] = cp?.introduced ? W.notYetAttempted : W.untestedCoverage
  } else {
    const wrongs = cp.recent.slice(-4).filter((x) => x === 'w' || x === 't').length
    if (wrongs) parts.recentWrong = Math.min(wrongs, 3) * W.recentWrong
    if (cp.repeatedMistakes) parts.repeatedMistake = Math.min(cp.repeatedMistakes, 3) * W.repeatedMistake
    if (cp.recent[cp.recent.length - 1] === 'cu') parts.shaky = W.shaky
    if (cp.nextReviewAt !== undefined && cp.nextReviewAt <= now) {
      parts.dueNow = W.dueNow
      parts.overdue = Math.min(W.overdueCap, ((now - cp.nextReviewAt) / DAY) * W.overduePerDay)
    }
    if (cp.status === 'reliable') parts.reliable = W.reliablePenalty
    if (cp.status === 'mastered') parts.mastered = W.masteredPenalty
    if (WEAK.includes(cp.status)) parts.weakStatus = 10
  }
  const score = Object.values(parts).reduce((a, b) => a + b, 0)
  return { score, parts }
}

export function describePriority(p: Priority): string {
  return Object.entries(p.parts)
    .filter(([, v]) => v !== 0)
    .map(([k, v]) => `${k} ${v > 0 ? '+' : ''}${Math.round(v)}`)
    .join(', ')
}

export function cardTopic(card: Card, topics: Map<string, Topic>) {
  return topics.get(card.topicId)
}
