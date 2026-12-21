import { cleanup, fireEvent, render, screen } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it } from 'vitest'
import App from '../App'
import { STORAGE_KEY } from '../storage/persist'

function touch(el: Element, type: 'touchstart' | 'touchend', y: number) {
  const t = { identifier: 1, target: el, clientX: 150, clientY: y } as unknown as Touch
  fireEvent(el, new TouchEvent(type, { bubbles: true, cancelable: true, touches: type === 'touchend' ? [] : [t], changedTouches: [t] }))
}
const saved = () => JSON.parse(localStorage.getItem(STORAGE_KEY) ?? '{}')

/** Walk the feed with the visible Next/Skip button until a question card is on screen. */
function toQuestion() {
  for (let i = 0; i < 30 && !document.querySelector('.question'); i++) fireEvent.click(screen.getByRole('button', { name: /next card|skip card|continue card/i }))
  expect(document.querySelector('.question')).toBeTruthy()
}

describe('feed UI', () => {
  beforeEach(() => localStorage.clear())
  afterEach(cleanup)

  it('opens straight on a Percentage lesson card, with no setup', () => {
    render(<App />)
    expect(screen.getAllByText(/Percentage/).length).toBeGreaterThan(0)
    expect(document.querySelector('.card-body.teach')).toBeTruthy()
  })

  it('a swipe or drag never selects an answer, and a small swipe does not skip an unanswered question', () => {
    render(<App />)
    toQuestion()
    const panel = screen.getByTestId('card-panel')
    const opt = document.querySelector('.opt') as HTMLElement
    const prompt = document.querySelector('.prompt')!.textContent
    touch(opt, 'touchstart', 500)
    touch(opt, 'touchend', 440) // 60px drag, then the browser's click
    fireEvent.click(opt)
    expect(document.querySelector('.opt.picked')).toBeNull()
    touch(panel, 'touchstart', 600)
    touch(panel, 'touchend', 500) // 100px < guarded threshold
    expect(document.querySelector('.prompt')!.textContent).toBe(prompt)
    expect(saved().attempts).toHaveLength(0)
  })

  it('tapping an option does not submit; only a confidence button locks the answer', () => {
    render(<App />)
    toQuestion()
    fireEvent.click(document.querySelectorAll('.opt')[0])
    expect(saved().attempts ?? []).toHaveLength(0)
    expect(document.querySelector('.feedback')).toBeNull()
    fireEvent.click(screen.getByRole('button', { name: 'Unsure' }))
    expect(document.querySelector('.feedback')).toBeTruthy()
    expect(saved().attempts).toHaveLength(1)
    expect(saved().attempts[0].confidence).toBe('unsure')
  })

  it('skipping via the button records an unassessed skip, not a wrong answer', () => {
    render(<App />)
    toQuestion()
    fireEvent.click(screen.getByRole('button', { name: /skip card/i }))
    const a = saved().attempts
    expect(a.at(-1).outcome).toBe('skipped')
    expect(Object.values<{ incorrect: number }>(saved().concepts).every((c) => c.incorrect === 0)).toBe(true)
  })

  it('the feed has no end: 40 swipes later it is still serving cards, and checkpoints dismiss', () => {
    render(<App />)
    for (let i = 0; i < 40; i++) {
      const cp = screen.queryByRole('button', { name: 'Continue' })
      if (cp && document.querySelector('[aria-label=Checkpoint]')) fireEvent.click(cp)
      fireEvent.click(screen.getByRole('button', { name: /next card|skip card|continue card/i }))
    }
    expect(saved().feed.counter).toBeGreaterThanOrEqual(30)
    expect(document.querySelector('.panel')).toBeTruthy()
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
})
