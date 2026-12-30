import { cleanup, fireEvent, render, screen, within } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it } from 'vitest'
import App from '../App'
import { content } from '../data'
import { STORAGE_KEY } from '../storage/persist'
import { QUESTION_TYPES, SUBJECTS, type Card } from '../types'

function touch(el: Element, type: 'touchstart' | 'touchend', y: number) {
  const t = { identifier: 1, target: el, clientX: 150, clientY: y } as unknown as Touch
  fireEvent(el, new TouchEvent(type, { bubbles: true, cancelable: true, touches: type === 'touchend' ? [] : [t], changedTouches: [t] }))
}
/** Card queries look only at the current card; the neighbouring cards are inert previews. */
const q = (sel: string) => document.querySelector('[data-current=true] ' + sel)
const qa = (sel: string) => document.querySelectorAll('[data-current=true] ' + sel)
const saved = () => JSON.parse(localStorage.getItem(STORAGE_KEY) ?? '{}')

/** Walk the feed with the visible Next/Skip button until a question card is on screen. */
function step() {
  const cp = document.querySelector('[aria-label=Checkpoint]')
  if (cp) fireEvent.click(within(cp as HTMLElement).getByRole('button', { name: 'Continue' }))
  fireEvent.click(screen.getAllByRole('button', { name: /next card|skip card|continue card/i })[0])
}
function toQuestion() {
  for (let i = 0; i < 60 && !q('.question .opt'); i++) step()
  expect(q('.question .opt')).toBeTruthy()
}

describe('feed UI', () => {
  beforeEach(() => {
    localStorage.clear()
    // jsdom: ask for reduced motion so page turns are instant (real browsers animate)
    window.matchMedia = ((query: string) => ({ matches: /reduce/.test(query), media: query, addEventListener() {}, removeEventListener() {}, addListener() {}, removeListener() {}, onchange: null, dispatchEvent: () => false })) as unknown as typeof window.matchMedia
  })
  afterEach(cleanup)

  it('opens straight on a Percentage lesson card, with no setup', () => {
    render(<App />)
    expect(screen.getAllByText(/Percentage/).length).toBeGreaterThan(0)
    expect(q('.card-body.teach')).toBeTruthy()
  })

  it('a swipe or drag never selects an answer, and a small swipe does not skip an unanswered question', () => {
    render(<App />)
    toQuestion()
    const panel = screen.getByTestId('card-panel')
    const opt = q('.opt') as HTMLElement
    const prompt = q('.prompt')!.textContent
    touch(opt, 'touchstart', 500)
    touch(opt, 'touchend', 440) // 60px drag, then the browser's click
    fireEvent.click(opt)
    expect(q('.opt.picked')).toBeNull()
    touch(panel, 'touchstart', 600)
    touch(panel, 'touchend', 500) // 100px < guarded threshold
    expect(q('.prompt')!.textContent).toBe(prompt)
    expect(saved().attempts).toHaveLength(0)
  })

  it('tapping an option does not submit; only a confidence button locks the answer', () => {
    render(<App />)
    toQuestion()
    fireEvent.click(qa('.opt')[0])
    expect(saved().attempts ?? []).toHaveLength(0)
    expect(q('.feedback')).toBeNull()
    fireEvent.click(screen.getByRole('button', { name: 'Unsure' }))
    expect(q('.feedback')).toBeTruthy()
    expect(saved().attempts).toHaveLength(1)
    expect(saved().attempts[0].confidence).toBe('unsure')
  })

  it('skipping via the button records an unassessed skip, not a wrong answer', () => {
    render(<App />)
    toQuestion()
    fireEvent.click(screen.getAllByRole('button', { name: /skip card/i })[0])
    const a = saved().attempts
    expect(a.at(-1).outcome).toBe('skipped')
    expect(Object.values<{ incorrect: number }>(saved().concepts).every((c) => c.incorrect === 0)).toBe(true)
  })

  it('the feed has no end: 40 swipes later it is still serving cards, and checkpoints dismiss', () => {
    render(<App />)
    for (let i = 0; i < 40; i++) step()
    expect(saved().feed.counter).toBeGreaterThanOrEqual(30)
    expect(q('.panel')).toBeTruthy()
  })

  it('every visible tab opens its screen', () => {
    render(<App />)
    for (const name of ['Progress', 'Repair', 'Settings', 'Feed']) {
      fireEvent.click(screen.getByRole('button', { name: new RegExp(name) }))
    }
    fireEvent.click(screen.getByRole('button', { name: /Settings/ }))
    expect(screen.getByText('Reset all progress…')).toBeTruthy()
    expect(screen.getByRole('button', { name: /Sign in/ })).toBeTruthy()
  })


  it('opens a saved card from Repair without removing its bookmark or changing recorded answers', () => {
    render(<App />)
    const cardId = saved().feed.history[saved().feed.pos].cardId
    fireEvent.click(screen.getByRole('button', { name: 'Save for later' }))
    const before = saved()
    fireEvent.click(screen.getByRole('button', { name: /^Repair/ }))
    fireEvent.click(screen.getByRole('button', { name: content.byId.get(cardId)!.title ?? content.byId.get(cardId)!.prompt.slice(0, 80) }))
    expect(saved().feed.history[saved().feed.pos].cardId).toBe(cardId)
    expect(saved().bookmarks).toEqual(before.bookmarks)
    expect(saved().attempts).toEqual(before.attempts)
    expect(q('.card-body.teach')).toBeTruthy()
  })

  it('cards have no source footer; a formula lesson is a set of horizontal flash cards', () => {
    render(<App />)
    expect(screen.queryByText(/written for this app/i)).toBeNull()
    expect(screen.queryByText(/Report a problem with this card/i)).toBeNull()
    expect(screen.getAllByLabelText(/Report a problem with this card/i).length).toBeGreaterThan(0) // small flag icon instead
    const slides = qa('.slides .slide')
    expect(slides.length).toBeGreaterThanOrEqual(3)
    expect(qa('.dots button').length).toBe(slides.length)
  })

  it('there is no pause control except inside a running lightning timer', () => {
    render(<App />)
    expect(screen.queryByRole('button', { name: /pause/i })).toBeNull()
    for (let i = 0; i < 80 && !q('.timer .pause-mini'); i++) {
      if (q('.question') && !q('.timer')) expect(screen.queryByRole('button', { name: /pause/i })).toBeNull()
      step()
    }
    const pause = q('.timer .pause-mini') as HTMLElement
    expect(pause).toBeTruthy()
    fireEvent.click(pause)
    expect(screen.getByRole('dialog', { name: 'Paused' })).toBeTruthy()
    fireEvent.click(screen.getByRole('button', { name: 'Resume' }))
    expect(screen.queryByRole('dialog', { name: 'Paused' })).toBeNull()
  })

  it('the menu button reaches Progress, Repair and Settings (the tab bar is hidden on phones)', () => {
    render(<App />)
    fireEvent.click(screen.getByRole('button', { name: 'Menu' }))
    fireEvent.click(within(screen.getByRole('dialog', { name: 'Menu' })).getByRole('button', { name: 'Progress' }))
    expect(screen.getByText(/to the exam/)).toBeTruthy()
  })

  it.each(SUBJECTS)('Practise beside $name on Progress serves only that section', ({ id, name }) => {
    render(<App />)
    fireEvent.click(screen.getByRole('button', { name: /Progress/ }))
    fireEvent.click(screen.getByRole('button', { name: `Practise ${name}` }))
    expect(screen.getByText(`Focused: ${name}`)).toBeTruthy()
    const start = saved().feed.history.length - 1
    for (let i = 0; i < 40; i++) step()
    const served = saved().feed.history.slice(start).map((h: { cardId: string }) => content.byId.get(h.cardId)!)
    expect(served.length).toBeGreaterThan(30)
    expect(new Set(served.map((c: Card) => c.subjectId))).toEqual(new Set([id]))
    // never more than two lessons in a row before a question
    for (let i = 2; i < served.length; i++) expect(served.slice(i - 2, i + 1).some((c: Card) => QUESTION_TYPES.includes(c.type))).toBe(true)
    fireEvent.click(screen.getByRole('button', { name: 'Back to the mixed feed' }))
    expect(screen.queryByText(/^Focused:/)).toBeNull()
  })

  it('a wrong answer adds to Repair and fixing it removes it, live in the repair feed', () => {
    render(<App />)
    const respond = (right: boolean) => {
      const card = content.byId.get(saved().feed.history[saved().feed.pos].cardId)!
      const text = card.options!.find((o) => (o.id === card.correctOptionId) === right)!.text
      fireEvent.click([...qa('.opt')].find((o) => o.textContent!.includes(text))!)
      fireEvent.click(screen.getByRole('button', { name: 'Sure' }))
    }
    toQuestion()
    respond(false)
    fireEvent.click(screen.getByRole('button', { name: /^Repair/ }))
    fireEvent.click(screen.getByRole('button', { name: 'Start repair feed (1)' }))
    expect(screen.getByText('Repair queue: 1 left')).toBeTruthy()
    toQuestion()
    respond(true)
    expect(screen.getByText(/Repair queue cleared/)).toBeTruthy()
    fireEvent.click(screen.getByRole('button', { name: /^Repair/ }))
    expect(screen.getByText(/Nothing to repair right now/)).toBeTruthy()
  })
})
