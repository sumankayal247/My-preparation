import { useEffect, useMemo, useRef, useState } from 'react'
import { content } from '../data'
import { decideSwipe, isDrag, lockAxis, makeWheel, type Nav } from '../engine/gestures'
import { focusConcepts, selectFocused, selectNext, type Selection } from '../engine/selector'
import { atEnd, currentEntry } from '../engine/state'
import { seeded } from '../engine/time'
import type { Store } from '../hooks/useStore'
import { QUESTION_TYPES, type HistoryEntry } from '../types'
import { CardView } from './Cards'

const GAP = 14 // px between stacked cards
const ANIM_MS = 340

/** The nearest element that can scroll on its own (a flash-card slide or the question body). */
const scroller = (t: EventTarget | null, root: HTMLElement | null): HTMLElement | null => {
  const el = t instanceof Element ? (t.closest('.slide, .scroll-y') as HTMLElement | null) : null
  return el ?? (root?.querySelector('.slide, .scroll-y') as HTMLElement | null) ?? null
}

export function Feed({ store, onExit, onNav, queueSize }: { store: Store; onExit: () => void; onNav: (s: 'progress' | 'repair' | 'settings') => void; queueSize: number }) {
  const { state } = store
  const [menu, setMenu] = useState(false)
  const [drag, setDrag] = useState(0) // px the whole stack is dragged (follows the finger)
  const [anim, setAnim] = useState(false) // css transition on while settling
  const busy = useRef(false)
  const pager = useRef<HTMLDivElement>(null)
  const gesture = useRef<{ x: number; y: number; t: number; target: EventTarget | null; mode: 'idle' | 'pager' | 'native' | 'slides'; dir: Nav; sc?: HTMLElement; sl0?: number; lastDx?: number } | null>(null)
  const suppressClick = useRef(0)
  const wheel = useRef(makeWheel())

  const entry = currentEntry(state)!
  const card = content.byId.get(entry.cardId)
  const isQ = !!card && QUESTION_TYPES.includes(card.type)
  const guarded = isQ && !entry.result // an unanswered question needs a deliberate swipe
  const blocked = state.paused || store.showCheckpoint || menu
  const canPrev = state.feed.pos > 0
  const reduced = state.settings.reducedMotion || (typeof window.matchMedia === 'function' && window.matchMedia('(prefers-reduced-motion: reduce)').matches)

  // Peek: decide the next card now so it can slide in under your finger. Committing uses the same choice.
  const nextEntry = useMemo<(HistoryEntry & { sel?: Selection }) | undefined>(() => {
    if (!atEnd(state)) return state.feed.history[state.feed.pos + 1]
    const rng = seeded(state.feed.counter * 7919 + 13)
    const now = Date.now()
    const sel = (store.focus && selectFocused(state, content, store.focus, now, rng)) || selectNext(state, content, now, rng)
    return { serial: state.feed.counter + 1, cardId: sel.cardId, pool: sel.pool, reason: sel.reason, sel }
  }, [state, store.focus])
  const focusLeft = useMemo(() => (store.focus?.repair ? focusConcepts(state, store.focus, Date.now()).length : null), [state, store.focus])
  const prevEntry = canPrev ? state.feed.history[state.feed.pos - 1] : undefined

  const latest = useRef({ guarded, blocked, canPrev, nextEntry, reduced })
  latest.current = { guarded, blocked, canPrev, nextEntry, reduced }

  const height = () => (pager.current?.clientHeight ?? 700) + GAP

  const settle = (dir: Nav) => {
    const L = latest.current
    if (busy.current || L.blocked) return
    if (dir === 'none' || (dir === 'prev' && !L.canPrev)) {
      if (drag !== 0) springBack()
      return
    }
    const finish = () => {
      setAnim(false)
      setDrag(0)
      busy.current = false
      if (dir === 'next') store.next(L.nextEntry?.sel ?? (L.nextEntry ? { cardId: L.nextEntry.cardId, pool: 'scheduled', reason: L.nextEntry.reason } : null))
      else store.prev()
    }
    if (L.reduced) return void finish()
    busy.current = true
    setAnim(true)
    setDrag(dir === 'next' ? -height() : height())
    setTimeout(finish, ANIM_MS)
  }
  const settleRef = useRef(settle)
  settleRef.current = settle

  const springBack = () => {
    if (latest.current.reduced) return setDrag(0)
    busy.current = true
    setAnim(true)
    setDrag(0)
    setTimeout(() => {
      setAnim(false)
      busy.current = false
    }, ANIM_MS)
  }
  const springRef = useRef(springBack)
  springRef.current = springBack

  /** Only start a page-drag when the inner scroller is at its edge, so reading a long card never flips it. */
  const atEdge = (n: Nav, target: EventTarget | null) => {
    const cur = pager.current?.querySelector('[data-current=true]') as HTMLElement | null
    const sc = scroller(target, cur)
    if (!sc) return true
    if (n === 'next') return sc.scrollTop + sc.clientHeight >= sc.scrollHeight - 3
    return sc.scrollTop <= 2
  }

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement
      if (['INPUT', 'TEXTAREA', 'SELECT'].includes(t.tagName) || e.repeat || e.metaKey || e.ctrlKey || e.altKey) return
      if (e.key === 'ArrowDown' || e.key === 'PageDown') (e.preventDefault(), settleRef.current('next'))
      if (e.key === 'ArrowUp' || e.key === 'PageUp') (e.preventDefault(), settleRef.current('prev'))
      if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
        const tr = document.querySelector('[data-current=true] .slides') as HTMLElement | null
        if (tr) tr.scrollBy({ left: (e.key === 'ArrowRight' ? 1 : -1) * tr.clientWidth, behavior: 'smooth' })
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [])

  // Native touch + wheel listeners (touchmove must be non-passive so the page-drag can own the gesture).
  useEffect(() => {
    const el = pager.current
    if (!el) return
    const onWheel = (e: WheelEvent) => {
      if (Math.abs(e.deltaX) > Math.abs(e.deltaY)) return
      const dir: Nav = e.deltaY > 0 ? 'next' : 'prev'
      if (!atEdge(dir, e.target)) return
      const n = wheel.current(e.deltaY, performance.now(), latest.current.guarded)
      if (n !== 'none') settleRef.current(n)
    }
    const onStart = (e: TouchEvent) => {
      if (e.touches.length !== 1 || busy.current || latest.current.blocked) return (gesture.current = null)
      const t = e.touches[0]
      gesture.current = { x: t.clientX, y: t.clientY, t: performance.now(), target: e.target, mode: 'idle', dir: 'none' }
    }
    const onMove = (e: TouchEvent) => {
      const g = gesture.current
      if (!g) return
      const t = e.touches[0]
      const dx = t.clientX - g.x
      const dy = t.clientY - g.y
      if (g.mode === 'idle') {
        const axis = lockAxis(dx, dy)
        if (axis === 'undecided') return
        if (axis === 'vertical') {
          g.dir = dy < 0 ? 'next' : 'prev'
          const allowed = g.dir === 'next' || latest.current.canPrev
          g.mode = allowed && atEdge(g.dir, g.target) ? 'pager' : 'native'
        } else {
          // horizontal: if the finger is on a flash-card carousel, drive it ourselves (reliable on every phone browser)
          const sc = g.target instanceof Element ? (g.target.closest('.slides') as HTMLElement | null) : null
          if (sc) {
            g.mode = 'slides'
            g.sc = sc
            g.sl0 = sc.scrollLeft
            sc.style.scrollSnapType = 'none'
          } else g.mode = 'native'
        }
      }
      if (g.mode === 'slides' && g.sc) {
        if (e.cancelable) e.preventDefault()
        g.lastDx = dx
        g.sc.scrollLeft = (g.sl0 ?? 0) - dx
        return
      }
      if (g.mode !== 'pager') return
      if (e.cancelable) e.preventDefault()
      const resist = latest.current.guarded && g.dir === 'next' ? 0.6 : 1 // unanswered questions feel "heavier"
      setDrag(dy * resist)
    }
    const onEnd = (e: TouchEvent) => {
      const g = gesture.current
      gesture.current = null
      if (!g) return
      const t = e.changedTouches[0]
      const dx = t.clientX - g.x
      const dy = t.clientY - g.y
      if (isDrag(dx, dy)) suppressClick.current = performance.now() + 400 // the click after a drag must not select anything
      if (g.mode === 'slides' && g.sc) {
        const sc = g.sc
        const w = sc.clientWidth || 1
        const speed = Math.abs(dx) / Math.max(performance.now() - g.t, 1)
        let idx = Math.round((g.sl0 ?? 0) / w)
        if (Math.abs(dx) > w * 0.25 || (speed > 0.4 && Math.abs(dx) > 30)) idx += dx < 0 ? 1 : -1
        idx = Math.max(0, Math.min(sc.children.length - 1, idx))
        sc.style.scrollSnapType = ''
        sc.scrollTo({ left: idx * w, behavior: latest.current.reduced ? 'auto' : 'smooth' })
        return
      }
      if (g.mode !== 'pager') return
      const n = decideSwipe(dx, dy, performance.now() - g.t, latest.current.guarded)
      if (n === 'none') springRef.current()
      else settleRef.current(n)
    }
    const onCancel = () => {
      const g = gesture.current
      if (g?.mode === 'slides' && g.sc) {
        g.sc.style.scrollSnapType = ''
        g.sc.scrollTo({ left: Math.round(g.sc.scrollLeft / (g.sc.clientWidth || 1)) * (g.sc.clientWidth || 1), behavior: 'smooth' })
      }
      if (gesture.current?.mode === 'pager') springRef.current()
      gesture.current = null
    }
    el.addEventListener('wheel', onWheel, { passive: true })
    el.addEventListener('touchstart', onStart, { passive: true })
    el.addEventListener('touchmove', onMove, { passive: false })
    el.addEventListener('touchend', onEnd)
    el.addEventListener('touchcancel', onCancel)
    return () => {
      el.removeEventListener('wheel', onWheel)
      el.removeEventListener('touchstart', onStart)
      el.removeEventListener('touchmove', onMove)
      el.removeEventListener('touchend', onEnd)
      el.removeEventListener('touchcancel', onCancel)
    }
  }, [])

  const onClickCapture = (e: React.MouseEvent) => {
    if (performance.now() < suppressClick.current) {
      e.stopPropagation()
      e.preventDefault()
    }
  }
  /** Gentle 3D tilt for mouse users only. */
  const onPointerMove = (e: React.PointerEvent) => {
    if (e.pointerType !== 'mouse' || reduced || busy.current) return
    const el = pager.current?.querySelector('[data-current=true] .panel') as HTMLElement | null
    if (!el) return
    const r = el.getBoundingClientRect()
    el.style.setProperty('--ry', `${((e.clientX - r.left) / r.width - 0.5) * 5}deg`)
    el.style.setProperty('--rx', `${-((e.clientY - r.top) / r.height - 0.5) * 4}deg`)
  }

  const answered = !!entry.result
  const nextLabel = isQ ? (answered ? 'Continue' : 'Skip') : 'Next'
  const trail = state.attempts.filter((a) => a.sessionId === state.session.id).slice(-10)

  const layers: { e: HistoryEntry; rel: -1 | 0 | 1 }[] = []
  if (prevEntry) layers.push({ e: prevEntry, rel: -1 })
  layers.push({ e: entry, rel: 0 })
  if (nextEntry) layers.push({ e: nextEntry, rel: 1 })
  const subject = card?.subjectId
  // While dragging towards a neighbour, tint the glow with that card's subject.
  const glowCard = drag < -4 && nextEntry ? content.byId.get(nextEntry.cardId) : drag > 4 && prevEntry ? content.byId.get(prevEntry.cardId) : card

  return (
    <section className="feed" aria-label="Learning feed" data-subject={glowCard?.subjectId ?? subject}>
      {store.focus && (
        <div className="focus-bar">
          <span>{focusLeft === null ? `Focused: ${store.focus.label}` : focusLeft > 0 ? `${store.focus.label}: ${focusLeft} left` : `${store.focus.label} cleared. Showing the mixed feed.`}</span>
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

      <div className="pager" ref={pager} onClickCapture={onClickCapture} onPointerMove={onPointerMove}>
        {layers.map(({ e, rel }) => (
          <div
            key={e.serial}
            className="layer"
            data-current={rel === 0}
            aria-hidden={rel !== 0}
            inert={rel !== 0}
            style={{ transform: `translate3d(0, calc(${rel} * (100% + ${GAP}px) + ${drag}px), 0)`, transition: anim ? `transform ${ANIM_MS}ms cubic-bezier(.22,.9,.28,1)` : 'none' }}
          >
            <div className="panel" data-testid={rel === 0 ? 'card-panel' : undefined}>
              <CardView store={store} entry={e} preview={rel !== 0} />
            </div>
          </div>
        ))}
      </div>

      {/* Phones: a slim hint instead of nav buttons. Desktop: full navigation. */}
      <button className="swipe-hint" onClick={() => settle('next')} disabled={blocked} aria-label={nextLabel + ' card'}>
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" aria-hidden><path d="m6 15 6-6 6 6" /></svg>
        {answered || !isQ ? 'Swipe up for next' : 'Swipe up to skip'}
      </button>
      <nav className="feed-nav" aria-label="Card navigation">
        <button onClick={() => settle('prev')} disabled={!canPrev || blocked} aria-label="Previous card">↑ Previous</button>
        <span className="pos" aria-label={`Card number ${state.feed.counter}`}>#{state.feed.counter}{!atEnd(state) ? ' (earlier)' : ''}</span>
        <button className={`primary ${answered || !isQ ? 'pulse' : ''}`} onClick={() => settle('next')} disabled={blocked} aria-label={nextLabel + ' card'}>{nextLabel} ↓</button>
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
