// Authoring helpers so the card bank stays compact and uniform.
import type { Card, CardType, Option, SourceType, Variant, Verification } from '../types'
import { CONFIG } from '../engine/config'
import { TOPICS } from './taxonomy'

const topicMap = new Map(TOPICS.map((t) => [t.id, t]))
const ids = ['a', 'b', 'c', 'd']

export const SRC_PACK = 'RRB NTPC CBT-1 High-Probability Revision pack'
export const SRC_ORIG = 'Original practice written for this app'
export const SRC_NOTE = 'Learning note written for this app'

interface Common {
  diff?: 1 | 2 | 3
  src?: string
  url?: string
  ver?: Verification
  obj?: string
  alt?: string
}

function base(id: string, type: CardType, topicId: string, concepts: string | string[], c: Common, sourceType: SourceType): Pick<Card, 'id' | 'type' | 'subjectId' | 'topicId' | 'conceptIds' | 'difficulty' | 'priorityBand' | 'priorityReason' | 'sourceTitle' | 'sourceType' | 'verification' | 'sourceUrl' | 'learningObjective'> {
  const topic = topicMap.get(topicId)
  if (!topic) throw new Error(`unknown topic ${topicId} in ${id}`)
  return {
    id, type, topicId, subjectId: topic.subjectId,
    conceptIds: Array.isArray(concepts) ? concepts : [concepts],
    difficulty: c.diff ?? 1,
    priorityBand: topic.priorityBand, priorityReason: topic.priorityReason,
    sourceTitle: c.src ?? SRC_ORIG, sourceType, verification: c.ver ?? 'verified', sourceUrl: c.url,
    learningObjective: c.obj ?? '',
  }
}

interface QOpts extends Common {
  type?: 'mcq' | 'lightning' | 'recall'
  variant?: Variant
  statements?: string[]
  notes?: (string | undefined)[] // aligned with the three wrong options
  time?: number
  pack?: string // pack item id, e.g. "M1"
  note?: string
  eventDate?: string
  sourceDate?: string
}

/** Question: correct answer first, then three wrong options (display order is shuffled at render time). */
export function q(id: string, topicId: string, concepts: string | string[], prompt: string, correct: string, wrong: [string, string, string], explanation: string, o: QOpts = {}): Card {
  const type = o.type ?? 'mcq'
  const options: Option[] = [correct, ...wrong].map((text, i) => ({ id: ids[i], text }))
  const distractorNotes: Record<string, string> = {}
  o.notes?.forEach((n, i) => n && (distractorNotes[ids[i + 1]] = n))
  const card: Card = {
    ...base(id, type, topicId, concepts, { ...o, src: o.pack ? `${SRC_PACK}, item ${o.pack}` : o.src }, 'original-practice'),
    variant: o.variant,
    prompt, options, correctOptionId: 'a', explanation, altExplanation: o.alt, statements: o.statements,
    distractorNotes: Object.keys(distractorNotes).length ? distractorNotes : undefined,
    timeLimitSeconds: type === 'lightning' ? (o.time ?? CONFIG.lightning.medium) : undefined,
    eventDate: o.eventDate, sourceDate: o.sourceDate, note: o.note,
  }
  card.learningObjective = o.obj ?? `Answer correctly and confidently: ${prompt.slice(0, 70)}`
  return card
}

interface TOpts extends Common {
  formula?: string
  vars?: string[]
  when?: string
  mistake?: string
  example?: string
  mnemonic?: string
  compare?: Card['compare']
  title?: string
  eventDate?: string
  sourceDate?: string
  note?: string
}

/** Teaching card (fact / formula / explain) linked to its retrieval questions. */
export function teach(id: string, topicId: string, type: 'fact' | 'formula' | 'explain', concepts: string | string[], title: string, prompt: string, body: string, linked: string[], objective: string, o: TOpts = {}): Card {
  return {
    ...base(id, type, topicId, concepts, { ...o, src: o.src ?? SRC_NOTE }, 'learning-note'),
    learningObjective: objective, title, prompt, body, linkedQuestionIds: linked,
    formula: o.formula, variables: o.vars, whenToUse: o.when, commonMistake: o.mistake, workedExample: o.example, mnemonic: o.mnemonic, compare: o.compare,
    eventDate: o.eventDate, sourceDate: o.sourceDate, note: o.note,
  }
}

/** Order-the-steps question: items given in the correct order. */
export function order(id: string, topicId: string, concepts: string | string[], prompt: string, items: string[], explanation: string, o: QOpts = {}): Card {
  return { ...base(id, 'mcq', topicId, concepts, o, 'original-practice'), variant: 'order', prompt, orderItems: items, explanation, learningObjective: o.obj ?? `Put the steps in order: ${prompt.slice(0, 60)}` }
}
