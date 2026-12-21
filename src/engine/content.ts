import type { Card, Topic } from '../types'
import { QUESTION_TYPES, TEACHING_TYPES } from '../types'

export interface Content {
  cards: Card[]
  byId: Map<string, Card>
  topics: Topic[]
  topicById: Map<string, Topic>
  /** concept -> question cards / teaching cards */
  questionsByConcept: Map<string, Card[]>
  teachingByConcept: Map<string, Card[]>
  concepts: string[]
}

export function buildContent(cards: Card[], topics: Topic[]): Content {
  const byId = new Map(cards.map((c) => [c.id, c]))
  const q = new Map<string, Card[]>()
  const t = new Map<string, Card[]>()
  for (const c of cards) {
    const target = QUESTION_TYPES.includes(c.type) ? q : TEACHING_TYPES.includes(c.type) ? t : null
    if (!target) continue
    for (const k of c.conceptIds) target.set(k, [...(target.get(k) ?? []), c])
  }
  const concepts = [...new Set(cards.flatMap((c) => c.conceptIds))]
  return { cards, byId, topics, topicById: new Map(topics.map((x) => [x.id, x])), questionsByConcept: q, teachingByConcept: t, concepts }
}

export interface Problem {
  cardId: string
  level: 'error' | 'incomplete'
  message: string
}

/** Validate the bank. 'incomplete' = a taught concept has no retrieval check yet (flagged, not hidden). */
export function validateContent(content: Content): Problem[] {
  const out: Problem[] = []
  const seen = new Set<string>()
  for (const c of content.cards) {
    if (seen.has(c.id)) out.push({ cardId: c.id, level: 'error', message: 'duplicate id' })
    seen.add(c.id)
    if (!content.topicById.has(c.topicId)) out.push({ cardId: c.id, level: 'error', message: `unknown topic ${c.topicId}` })
    if (c.conceptIds.length === 0) out.push({ cardId: c.id, level: 'error', message: 'no concept ids' })
    if (QUESTION_TYPES.includes(c.type)) {
      if (c.variant === 'order') {
        if (!c.orderItems || c.orderItems.length < 3) out.push({ cardId: c.id, level: 'error', message: 'order card needs items' })
      } else {
        if (!c.options || c.options.length !== 4) out.push({ cardId: c.id, level: 'error', message: 'needs exactly 4 options' })
        else if (!c.options.some((o) => o.id === c.correctOptionId)) out.push({ cardId: c.id, level: 'error', message: 'correct option missing' })
        else if (new Set(c.options.map((o) => o.text)).size !== 4) out.push({ cardId: c.id, level: 'error', message: 'duplicate option text' })
      }
      if (!c.explanation) out.push({ cardId: c.id, level: 'error', message: 'missing explanation' })
    }
    if (TEACHING_TYPES.includes(c.type)) {
      const linked = (c.linkedQuestionIds ?? []).map((id) => content.byId.get(id)).filter(Boolean) as Card[]
      for (const id of c.linkedQuestionIds ?? []) if (!content.byId.has(id)) out.push({ cardId: c.id, level: 'error', message: `linked question ${id} not found` })
      for (const k of c.conceptIds) {
        const tests = content.questionsByConcept.get(k) ?? []
        if (tests.length === 0) out.push({ cardId: c.id, level: 'incomplete', message: `concept ${k} has no retrieval question` })
      }
      if (linked.length === 0) out.push({ cardId: c.id, level: 'incomplete', message: 'no linked follow-up question' })
      for (const l of linked) if (!l.conceptIds.some((k) => c.conceptIds.includes(k))) out.push({ cardId: c.id, level: 'error', message: `linked ${l.id} tests a different concept` })
    }
    if (c.topicId.startsWith('ga-ca') || c.topicId === 'current-affairs') {
      if (!c.eventDate || !c.sourceDate) out.push({ cardId: c.id, level: 'error', message: 'current-affairs card needs eventDate and sourceDate' })
    }
    if ((c.examYear || c.shift) && c.sourceType !== 'official-pyq' && c.sourceType !== 'published-question') out.push({ cardId: c.id, level: 'error', message: 'examYear/shift only allowed on verified PYQs' })
  }
  return out
}
