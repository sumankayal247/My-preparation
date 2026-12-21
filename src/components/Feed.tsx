import { useEffect, useRef } from 'react'
import { content } from '../data'
import { classifySwipe, isDrag, makeWheel, type Nav } from '../engine/gestures'
import { atEnd, currentEntry } from '../engine/state'
import type { Store } from '../hooks/useStore'
import { QUESTION_TYPES } from '../types'
import { CardView } from './Cards'

export function Feed({ store, onExit }: { store: Store; onExit: () => void }) {
  const { state } = store
  const entry = currentEntry(state)!
  const card = content.byId.get(entry.cardId)
  const isQ = !!card && QUESTION_TYPES.includes(card.type)
  const guarded = isQ && !entry.result // an unanswered question needs a deliberate swipe
  const panel = useRef<HTMLDivElement>(null)
  const touch = useRef<{ x: number; y: number } | null>(null)
  const suppressClick = useRef(0)
  const wheel = useRef(makeWheel())
  const blocked = state.paused || store.showCheckpoint

  const go = (n: Nav) => {
    if (blocked || n === 'none') return
    n === 'next' ? store.next() : store.prev()
  }
  const goRef = useRef(go)
  goRef.current = go

  /** Only navigate when the inner scroller is at its edge, so reading a long card never flips it. */
  const atEdge = (n: Nav) => {
    const sc = panel.current?.querySelector('.scroll') as HTMLElement | null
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
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [])

  useEffect(() => {
    const el = panel.current
    if (!el) return
    const onWheel = (e: WheelEvent) => {
      const dir: Nav = e.deltaY > 0 ? 'next' : 'prev'
      if (!atEdge(dir)) return
      const n = wheel.current(e.deltaY, performance.now(), guarded)
      if (n !== 'none') goRef.current(n)
    }
    el.addEventListener('wheel', onWheel, { passive: true })
    return () => el.removeEventListener('wheel', onWheel)
  })

  const onTouchStart = (e: React.TouchEvent) => {
    const t = e.touches[0]
    touch.current = { x: t.clientX, y: t.clientY }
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
    if (n !== 'none' && atEdge(n)) go(n)
  }
  const onClickCapture = (e: React.MouseEvent) => {
    if (performance.now() < suppressClick.current) {
      e.stopPropagation()
      e.preventDefault()
    }
  }

  const answered = !!entry.result
  const nextLabel = isQ ? (answered ? 'Continue' : 'Skip') : 'Next'
  const canPrev = state.feed.pos > 0

  return (
    <section className="feed" aria-label="Learning feed">
      {store.focus && (
        <div className="focus-bar">
          <span>Focused: {store.focus.label}</span>
          <button onClick={() => store.startFocus(null)}>Back to the mixed feed</button>
        </div>
      )}
      <div
        key={entry.serial}
        ref={panel}
        className={`panel ${state.settings.reducedMotion ? 'still' : ''}`}
        data-testid="card-panel"
        onTouchStart={onTouchStart}
        onTouchEnd={onTouchEnd}
        onClickCapture={onClickCapture}
      >
        <CardView store={store} entry={entry} />
      </div>

      <nav className="feed-nav" aria-label="Card navigation">
        <button onClick={() => store.prev()} disabled={!canPrev || blocked} aria-label="Previous card">↑ Previous</button>
        <span className="pos" aria-label={`Card number ${state.feed.counter}`}>
          #{state.feed.counter}{!atEnd(state) ? ' (earlier)' : ''}
        </span>
        <button className={`primary ${answered || !isQ ? 'pulse' : ''}`} onClick={() => store.next()} disabled={blocked} aria-label={nextLabel + ' card'}>{nextLabel} ↓</button>
      </nav>
      <div className="feed-tools">
        <button className="linkish" onClick={() => store.pause(true)}>⏸ Pause</button>
      </div>

      {state.paused && (
        <div className="overlay" role="dialog" aria-label="Paused">
          <div className="sheet">
            <h3>Paused</h3>
            <p>Your progress is saved after every answer. Come back any time; nothing is lost and there is no streak to protect.</p>
            <button className="primary" onClick={() => store.pause(false)}>Resume</button>
            <button onClick={() => (store.pause(false), onExit())}>Save &amp; exit (see summary)</button>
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
          <button onClick={() => { store.checkpointDone(); store.pause(true) }}>Pause</button>
          <button onClick={() => { store.checkpointDone(); onExit() }}>Summary</button>
        </div>
      </div>
    </div>
  )
}
