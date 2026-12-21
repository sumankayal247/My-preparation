import { describe, expect, it } from 'vitest'
import { content } from '../data'
import { validateContent } from '../engine/content'
import { QUESTION_TYPES, TEACHING_TYPES } from '../types'

describe('content bank', () => {
  const problems = validateContent(content)
  it('has no errors', () => expect(problems.filter((p) => p.level === 'error')).toEqual([]))
  it('every teaching card has a linked retrieval check (none incomplete)', () => expect(problems.filter((p) => p.level === 'incomplete')).toEqual([]))
  it('every concept taught has at least one question', () => {
    for (const c of content.cards.filter((x) => TEACHING_TYPES.includes(x.type))) for (const k of c.conceptIds) expect(content.questionsByConcept.get(k)?.length, `${c.id}:${k}`).toBeGreaterThan(0)
  })
  it('every linked question tests the same concept', () => {
    for (const c of content.cards.filter((x) => TEACHING_TYPES.includes(x.type))) for (const id of c.linkedQuestionIds ?? []) expect(content.byId.get(id)!.conceptIds.some((k) => c.conceptIds.includes(k)), `${c.id}->${id}`).toBe(true)
  })
  it('concepts with several questions give different follow-ups', () => {
    const multi = [...content.questionsByConcept.values()].filter((qs) => qs.length > 1).length
    expect(multi).toBeGreaterThan(30)
  })
  it('invents no exam provenance', () => {
    for (const c of content.cards) {
      expect(c.examYear).toBeUndefined()
      expect(c.shift).toBeUndefined()
      expect(['official-pyq', 'published-question']).not.toContain(c.sourceType)
    }
  })
  it('current-affairs cards are dated, sourced and flagged for review', () => {
    for (const c of content.cards.filter((x) => x.topicId === 'current-affairs')) {
      expect(c.eventDate, c.id).toBeTruthy()
      expect(c.sourceDate, c.id).toBeTruthy()
      expect(c.verification).toBe('needs-review')
    }
  })
  it('all question types are recognised', () => {
    for (const c of content.cards) expect([...QUESTION_TYPES, ...TEACHING_TYPES]).toContain(c.type)
  })
})
