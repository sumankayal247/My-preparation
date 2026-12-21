import { useEffect, useRef, useState } from 'react'
import { content } from '../data'
import { classifySwipe, isDrag, makeWheel, type Nav } from '../engine/gestures'
import { atEnd, currentEntry } from '../engine/state'
import type { Store } from '../hooks/useStore'
import { QUESTION_TYPES } from '../types'
import { CardView } from './Cards'

/** The nearest element that can scroll on its own (a flash-card slide or the question body). */
const scroller = (t: EventTarget | null, root: HTMLElement | null): HTMLElement | null => {
  const el = t instanceof Element ? (t.closest('.slide, .scroll-y') as HTMLElement | null) : null
  return el ?? (root?.querySelector('.slide, .scroll-y') as HTMLElement | null) ?? null
}

export function Feed({ store, onExit, onNav, queueSize }: { store: Store; onExit: () => void; onNav: (s: 'progress' | 'repair' | 'settings') => void; queueSize: number }) {
  const [menu, setMenu] = useState(false)
  const { state } = store
  const entry = currentEntry(state)!
  const card = content.byId.get(entry.cardId)
  const isQ = !!card && QUESTION_TYPES.includes(card.type)
  const guarded = isQ && !entry.result // an unanswered question needs a deliberate swipe
  const panel = useRef<HTMLDivElement>(null)
  const touch = useRef<{ x: number; y: number; target: EventTarget | null } | null>(null)
  const suppressClick = useRef(0)
  const wheel = useRef(makeWheel())
  const blocked = state.paused || store.showCheckpoint || menu

  const go = (n: Nav) => {
    if (blocked || n === 'none') return
    n === 'next' ? store.next() : store.prev()
  }
  const goRef = useRef(go)
  goRef.current = go

  /** Only navigate when the inner scroller is at its edge, so reading a long card never flips it. */
  const atEdge = (n: Nav, target: EventTarget | null) => {
    const sc = scroller(target, panel.current)
    if (!sc) return true
    if (n === 'next') return sc.scrollTop + sc.clientHeight >= sc.scrollHeight - 3
    return sc.scrollTop <= 2
  }

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement
      if (['INPUT', 'TEXTAREA', 'SELECT'].includes(t.tagName) || e.repeat || e.metaKey || e.ctrlKey || e.altKey) return
      if (e.key === 'ArrowDown' || e.key === 'PageDown') (e.preventDefault(), goRef.current('next'))
      if (e.key === 'ArrowUp' || e.key === 'PageUp') (e.preventDefault(), goRef.current('prev'))
      if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
        const tr = document.querySelector('.slides') as HTMLElement | null
        if (tr) tr.scrollBy({ left: (e.key === 'ArrowRight' ? 1 : -1) * tr.clientWidth, behavior: 'smooth' })
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [])

  useEffect(() => {
    const el = panel.current
    if (!el) return
    const onWheel = (e: WheelEvent) => {
      if (Math.abs(e.deltaX) > Math.abs(e.deltaY)) return // horizontal scroll belongs to the flash cards
      const dir: Nav = e.deltaY > 0 ? 'next' : 'prev'
      if (!atEdge(dir, e.target)) return
      const n = wheel.current(e.deltaY, performance.now(), guarded)
      if (n !== 'none') goRef.current(n)
    }
    el.addEventListener('wheel', onWheel, { passive: true })
    return () => el.removeEventListener('wheel', onWheel)
  })

  const onTouchStart = (e: React.TouchEvent) => {
    const t = e.touches[0]
    touch.current = { x: t.clientX, y: t.clientY, target: e.target }
  }
  const onTouchEnd = (e: React.TouchEvent) => {
    const s = touch.current
    touch.current = null
    if (!s) return
    const t = e.changedTouches[0]
    const dx = t.clientX - s.x
    const dy = t.clientY - s.y
    if (isDrag(dx, dy)) suppressClick.current = performance.now() + 400 // the click after a drag must not select anything
    const n = classifySwipe(dx, dy, guarded)
    if (n !== 'none' && atEdge(n, s.target)) go(n)
  }
  const onClickCapture = (e: React.MouseEvent) => {
    if (performance.now() < suppressClick.current) {
      e.stopPropagation()
      e.preventDefault()
    }
  }
  /** Gentle 3D tilt for mouse users only. */
  const onPointerMove = (e: React.PointerEvent) => {
    if (e.pointerType !== 'mouse' || state.settings.reducedMotion) return
    const el = panel.current
    if (!el) return
    const r = el.getBoundingClientRect()
    el.style.setProperty('--ry', `${((e.clientX - r.left) / r.width - 0.5) * 5}deg`)
    el.style.setProperty('--rx', `${-((e.clientY - r.top) / r.height - 0.5) * 4}deg`)
  }
  const onPointerLeave = () => {
    panel.current?.style.setProperty('--ry', '0deg')
    panel.current?.style.setProperty('--rx', '0deg')
  }

  const answered = !!entry.result
  const nextLabel = isQ ? (answered ? 'Continue' : 'Skip') : 'Next'
  const canPrev = state.feed.pos > 0
  const trail = state.attempts.filter((a) => a.sessionId === state.session.id).slice(-10)

  return (
    <section className="feed" aria-label="Learning feed" data-subject={card?.subjectId}>
      {store.focus && (
        <div className="focus-bar">
          <span>Focused: {store.focus.label}</span>
          <button onClick={() => store.startFocus(null)}>Back to the mixed feed</button>
        </div>
      )}
      <button className="menu-btn" aria-label="Menu" aria-haspopup="dialog" onClick={() => { if (card?.type === 'lightning' && !entry.result && state.settings.timerOn) store.pause(true); setMenu(true) }}>
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" aria-hidden><path d="M4 7h16M4 12h16M4 17h16" /></svg>
      </button>
      {trail.length > 0 && (
        <div className="trail" aria-label="Your last answers">
          {trail.map((a, i) => <i key={a.at + ':' + i} className={a.outcome} />)}
        </div>
      )}
      <div className="deck">
        <div
          key={entry.serial}
          ref={panel}
          className={`panel ${state.settings.reducedMotion ? 'still' : ''}`}
          data-testid="card-panel"
          onTouchStart={onTouchStart}
          onTouchEnd={onTouchEnd}
          onClickCapture={onClickCapture}
          onPointerMove={onPointerMove}
          onPointerLeave={onPointerLeave}
        >
          <CardView store={store} entry={entry} />
        </div>
      </div>

      {/* Phones: a slim hint instead of nav buttons. Desktop: full navigation. */}
      <button className="swipe-hint" onClick={() => store.next()} disabled={blocked} aria-label={nextLabel + ' card'}>
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" aria-hidden><path d="m6 15 6-6 6 6" /></svg>
        {answered || !isQ ? 'Swipe up for next' : 'Swipe up to skip'}
      </button>
      <nav className="feed-nav" aria-label="Card navigation">
        <button onClick={() => store.prev()} disabled={!canPrev || blocked} aria-label="Previous card">↑ Previous</button>
        <span className="pos" aria-label={`Card number ${state.feed.counter}`}>#{state.feed.counter}{!atEnd(state) ? ' (earlier)' : ''}</span>
        <button className={`primary ${answered || !isQ ? 'pulse' : ''}`} onClick={() => store.next()} disabled={blocked} aria-label={nextLabel + ' card'}>{nextLabel} ↓</button>
      </nav>

      {state.paused && (
        <div className="overlay" role="dialog" aria-label="Paused">
          <div className="sheet">
            <h3>Timer paused</h3>
            <p>The question is hidden while the clock is stopped. Your progress is saved after every answer.</p>
            <button className="primary" onClick={() => store.pause(false)}>Resume</button>
            <button onClick={() => (store.pause(false), onExit())}>Save &amp; exit (see summary)</button>
          </div>
        </div>
      )}
      {menu && (
        <div className="overlay light" role="dialog" aria-label="Menu" onClick={() => setMenu(false)}>
          <div className="sheet small" onClick={(e) => e.stopPropagation()}>
            <h3>Menu</h3>
            <button onClick={() => (setMenu(false), onNav('progress'))}>Progress</button>
            <button onClick={() => (setMenu(false), onNav('repair'))}>Repair queue{queueSize > 0 ? ` (${queueSize})` : ''}</button>
            <button onClick={() => (setMenu(false), onNav('settings'))}>Settings</button>
            <button onClick={() => (setMenu(false), onExit())}>Session summary</button>
            <button className="primary" onClick={() => { setMenu(false); store.pause(false) }}>Back to the card</button>
          </div>
        </div>
      )}
      {store.showCheckpoint && <Checkpoint store={store} onExit={onExit} />}
    </section>
  )
}

function Checkpoint({ store, onExit }: { store: Store; onExit: () => void }) {
  const { state } = store
  const recent = state.attempts.filter((a) => a.sessionId === state.session.id).slice(-state.settings.checkpointEvery)
  const done = recent.filter((a) => a.outcome !== 'skipped')
  const right = done.filter((a) => a.outcome === 'correct').length
  const missed = done.filter((a) => a.outcome !== 'correct')
  const names = [...new Set(missed.map((a) => content.topicById.get(a.topicId)?.name).filter(Boolean))].slice(0, 3)
  return (
    <div className="overlay light" role="dialog" aria-label="Checkpoint">
      <div className="sheet small">
        <h3>Quick checkpoint</h3>
        <p>{done.length ? `${right} of ${done.length} answered right in the last stretch.` : 'You mostly read through this stretch.'}{names.length ? ` Revisit: ${names.join(', ')}.` : ''}</p>
        <div className="row">
          <button className="primary" onClick={store.checkpointDone}>Continue</button>
          <button onClick={() => { store.checkpointDone(); onExit() }}>Summary</button>
        </div>
      </div>
    </div>
  )
}
