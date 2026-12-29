import type { AppState, SubjectId, Topic } from '../types'
import { SUBJECTS } from '../types'
import { CONFIG } from './config'
import { repairInfo, STRONG, WEAK } from './concepts'
import type { Content } from './content'

export type TopicVerdict = 'untested' | 'early' | 'needs-work' | 'improving' | 'reliable'
export const VERDICT_LABEL: Record<TopicVerdict, string> = {
  untested: 'Untested', early: 'Too early to judge', 'needs-work': 'Needs work', improving: 'Improving', reliable: 'Reliable',
}

export interface TopicStats {
  topic: Topic
  concepts: string[]
  introduced: number
  attempts: number
  distinctQuestions: number
  recentAccuracy: number | null
  confidenceAdjusted: number | null
  weak: number
  strong: number
  due: number
  repeatedMistakes: number
  verdict: TopicVerdict
}

export function topicStats(state: AppState, content: Content, now: number): TopicStats[] {
  return content.topics.map((topic) => {
    const concepts = [...new Set(content.cards.filter((c) => c.topicId === topic.id).flatMap((c) => c.conceptIds))]
    const cps = concepts.map((k) => state.concepts[k]).filter(Boolean)
    const att = state.attempts.filter((a) => a.topicId === topic.id && a.outcome !== 'skipped')
    const recent = att.slice(-8)
    const acc = recent.length ? recent.filter((a) => a.outcome === 'correct').length / recent.length : null
    const adj = recent.length ? recent.reduce((s, a) => s + (a.outcome === 'correct' ? (a.confidence === 'sure' ? 1 : a.confidence === 'unsure' ? 0.5 : 0.25) : 0), 0) / recent.length : null
    const weak = cps.filter((c) => WEAK.includes(c.status)).length
    const strong = cps.filter((c) => STRONG.includes(c.status)).length
    const due = cps.filter((c) => repairInfo(c, now)?.kind === 'due').length
    const attempted = cps.filter((c) => c.attempts > 0).length
    let verdict: TopicVerdict = 'untested'
    if (cps.some((c) => c.introduced)) verdict = 'early'
    if (att.length >= CONFIG.minAttemptsForTopicVerdict) {
      if (weak >= Math.max(1, attempted / 2)) verdict = 'needs-work'
      else if (strong >= Math.max(2, Math.ceil(concepts.length * 0.6)) && weak === 0) verdict = 'reliable'
      else verdict = 'improving'
    }
    return {
      topic, concepts, introduced: cps.filter((c) => c.introduced).length, attempts: att.length,
      distinctQuestions: new Set(att.map((a) => a.cardId)).size, recentAccuracy: acc, confidenceAdjusted: adj,
      weak, strong, due, repeatedMistakes: cps.reduce((s, c) => s + c.repeatedMistakes, 0), verdict,
    }
  })
}

export function subjectSummary(stats: TopicStats[], id: SubjectId) {
  const t = stats.filter((s) => s.topic.subjectId === id)
  return { subject: SUBJECTS.find((s) => s.id === id)!, topics: t, attempts: t.reduce((a, s) => a + s.attempts, 0), untested: t.filter((s) => s.verdict === 'untested').length }
}

export interface RepairItem {
  conceptId: string
  topicId: string
  subjectId: SubjectId
  reason: string
  kind: 'missed' | 'shaky' | 'due'
  status: string
  attempts: number
}

/** Concepts that need repair now (missed or shaky), plus routine 'due' reviews; see needsRepair. */
export function repairQueue(state: AppState, content: Content, now: number): RepairItem[] {
  const out: RepairItem[] = []
  for (const k of content.concepts) {
    const cp = state.concepts[k]
    if (!cp) continue
    const info = repairInfo(cp, now)
    if (!info) continue
    const card = (content.questionsByConcept.get(k) ?? content.teachingByConcept.get(k) ?? [])[0]
    if (!card) continue
    out.push({ conceptId: k, topicId: card.topicId, subjectId: card.subjectId, reason: info.reason, kind: info.kind, status: cp.status, attempts: cp.attempts })
  }
  const rank = { missed: 0, shaky: 1, due: 2 }
  return out.sort((a, b) => rank[a.kind] - rank[b.kind])
}

/** The real to-do list. Routine reviews are left out: the mixed feed brings those back by itself. */
export function needsRepair(state: AppState, content: Content, now: number): RepairItem[] {
  return repairQueue(state, content, now).filter((r) => r.kind !== 'due')
}

export function sessionSummary(state: AppState, content: Content, now: number) {
  const mine = state.attempts.filter((a) => a.sessionId === state.session.id)
  const byTopic = new Map<string, { right: number; wrong: number }>()
  for (const a of mine) {
    if (a.outcome === 'skipped') continue
    const e = byTopic.get(a.topicId) ?? { right: 0, wrong: 0 }
    a.outcome === 'correct' ? e.right++ : e.wrong++
    byTopic.set(a.topicId, e)
  }
  const name = (id: string) => content.topicById.get(id)?.name ?? id
  const needs = [...byTopic].filter(([, v]) => v.wrong > 0 && v.wrong >= v.right).map(([id]) => name(id))
  const better = [...byTopic].filter(([, v]) => v.right > 0 && v.wrong === 0).map(([id]) => name(id))
  const queue = needsRepair(state, content, now)
  const dueCount = repairQueue(state, content, now).length - queue.length
  return { stats: state.session, fromAttempts: mine.length, needs, better, repairCount: queue.length, dueCount, firstRepair: queue.slice(0, 3).map((q) => name(q.topicId)) }
}
