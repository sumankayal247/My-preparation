import { useEffect, useMemo, useRef, useState } from 'react'
import { content } from '../data'
import { CONFIG } from '../engine/config'
import { STATUS_LABEL } from '../engine/concepts'
import type { Store } from '../hooks/useStore'
import { QUESTION_TYPES, SUBJECTS, type Card, type Confidence, type HistoryEntry } from '../types'
import { blip, shuffled } from './util'

const TYPE_LABEL: Record<string, string> = { fact: 'Fact Drop', formula: 'Formula Flash', explain: 'Mini Explain', mcq: 'Question', lightning: 'Lightning', recall: 'Memory Test' }
const VARIANT_LABEL: Record<string, string> = { 'spot-error': 'Spot the error', statements: 'Statements', compare: 'Compare', order: 'Arrange', 'missing-step': 'Missing step' }

export function Header({ card, store }: { card: Card; store: Store }) {
  const subject = SUBJECTS.find((s) => s.id === card.subjectId)!
  const topic = content.topicById.get(card.topicId)
  const saved = store.state.bookmarks.includes(card.id)
  const flagged = store.state.flagged.includes(card.id)
  return (
    <header className="card-head">
      <div className="chips">
        <span className={`chip type t-${card.type}`}>{TYPE_LABEL[card.type]}</span>
        {card.variant && card.variant !== 'standard' && <span className="chip variant">{VARIANT_LABEL[card.variant]}</span>}
        <span className="chip subj">{subject.short}</span>
        <span className="chip topic">{topic?.name}</span>
        {card.verification === 'needs-review' && <span className="chip verify" title={card.note}>⚠ verify{card.eventDate ? ` · ${card.eventDate}` : ''}</span>}
      </div>
      <div className="head-actions">
        <button className={`icon ${saved ? 'on' : ''}`} aria-pressed={saved} aria-label={saved ? 'Remove bookmark' : 'Save for later'} onClick={() => store.bookmark(card.id)}>
          <svg width="22" height="22" viewBox="0 0 24 24" fill={saved ? 'currentColor' : 'none'} stroke="currentColor" strokeWidth="2" strokeLinejoin="round" aria-hidden><path d="M6 3h12v18l-6-4-6 4z" /></svg>
        </button>
        <button className={`icon flag ${flagged ? 'on' : ''}`} aria-pressed={flagged} aria-label={flagged ? 'Undo report: this card is hidden' : 'Report a problem with this card'} title={flagged ? 'Reported: hidden from now on (tap to undo)' : 'Report a problem'} onClick={() => store.flag(card.id)}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill={flagged ? 'currentColor' : 'none'} stroke="currentColor" strokeWidth="2" strokeLinejoin="round" aria-hidden><path d="M5 21V4M5 4h12l-2 4 2 4H5" /></svg>
        </button>
      </div>
    </header>
  )
}

interface Slide { key: string; label: string; node: React.ReactNode }

/** Fact / Formula / Mini Explain as horizontal flash cards: one idea per slide, no long vertical scroll. */
export function TeachCard({ card, store }: { card: Card; store: Store; entry: HistoryEntry }) {
  const progress = store.state.cards[card.id]
  const sched = store.state.scheduled.find((x) => card.conceptIds.includes(x.conceptId) && x.kind === 'test')
  const away = sched ? Math.max(1, sched.dueAtIndex - store.state.feed.counter) : null
  const done = progress?.familiarity
  const track = useRef<HTMLDivElement>(null)
  const [idx, setIdx] = useState(0)

  const slides: Slide[] = []
  slides.push({
    key: 'idea', label: 'The idea',
    node: (
      <>
        <h2 className="hook">{card.title ?? card.prompt}</h2>
        {card.title && <p className="lead">{card.prompt}</p>}
        {card.body && <p className="text">{card.body}</p>}
      </>
    ),
  })
  if (card.formula || card.variables || card.whenToUse) {
    slides.push({
      key: 'formula', label: 'Formula',
      node: (
        <>
          {card.formula && <div className="formula" aria-label="Formula">{card.formula}</div>}
          {card.variables && <ul className="vars">{card.variables.map((v) => <li key={v}>{v}</li>)}</ul>}
          {card.whenToUse && <div className="note use"><b>When to use</b>{card.whenToUse}</div>}
        </>
      ),
    })
  }
  if (card.compare) {
    slides.push({
      key: 'compare', label: 'Compare',
      node: (
        <table className="compare">
          <thead><tr><th>{card.compare.headers[0]}</th><th>{card.compare.headers[1]}</th></tr></thead>
          <tbody>{card.compare.rows.map((r) => <tr key={r[0]}><td>{r[0]}</td><td>{r[1]}</td></tr>)}</tbody>
        </table>
      ),
    })
  }
  if (card.workedExample) slides.push({ key: 'example', label: 'Example', node: <div className="note example big"><b>Worked example</b>{card.workedExample}</div> })
  if (card.commonMistake || card.mnemonic) {
    slides.push({
      key: 'watch', label: 'Remember',
      node: (
        <>
          {card.commonMistake && <div className="note mistake big"><b>Common mistake</b>{card.commonMistake}</div>}
          {card.mnemonic && <div className="note mnemonic big"><b>Memory hook</b>{card.mnemonic}</div>}
        </>
      ),
    })
  }

  const onScroll = () => {
    const el = track.current
    if (el) setIdx(Math.round(el.scrollLeft / Math.max(1, el.clientWidth)))
  }
  const goTo = (i: number) => track.current?.scrollTo({ left: i * track.current.clientWidth, behavior: store.state.settings.reducedMotion ? 'auto' : 'smooth' })

  return (
    <div className="card-body teach">
      <div className="slides" ref={track} onScroll={onScroll} data-testid="slides">
        {slides.map((sl) => (
          <section key={sl.key} className="slide" aria-label={sl.label}>
            <div className="slide-label">{sl.label}</div>
            {sl.node}
          </section>
        ))}
      </div>
      {slides.length > 1 && (
        <div className="dots" role="tablist" aria-label="Flash card slides">
          {slides.map((sl, i) => <button key={sl.key} role="tab" aria-selected={i === idx} aria-label={`${sl.label} (${i + 1} of ${slides.length})`} className={i === idx ? 'on' : ''} onClick={() => goTo(i)} />)}
          {idx === 0 && <span className="swipe-side">swipe ← →</span>}
        </div>
      )}
      <div className="familiar" role="group" aria-label="How well do you know this?">
        <button className={done === 'got-it' ? 'sel' : ''} onClick={() => store.familiar(card.id, 'got-it')}>Got it</button>
        <button className={done === 'unsure' ? 'sel' : ''} onClick={() => store.familiar(card.id, 'unsure')}>Unsure</button>
        <button className={done === 'test-later' ? 'sel' : ''} onClick={() => store.familiar(card.id, 'test-later')}>Test me later</button>
      </div>
      <p className="hint tight">“Got it” is only a self-report. A check on this comes up {away ? `in ~${away} card${away > 1 ? 's' : ''}` : 'soon'}, and that is what counts.</p>
    </div>
  )
}

function useStartTime(serial: number) {
  const t = useRef(Date.now())
  useEffect(() => {
    t.current = Date.now()
  }, [serial])
  return t
}

/** MCQ, Lightning Round, Memory Test, and the order variant. */
export function QuestionCard({ card, store, entry, preview = false }: { card: Card; store: Store; entry: HistoryEntry; preview?: boolean }) {
  const result = entry.result
  const isOrder = card.variant === 'order'
  const isRecall = card.type === 'recall'
  const lightning = card.type === 'lightning'
  const timerSetting = lightning && store.state.settings.timerOn
  const timed = timerSetting && !preview // a neighbouring (preview) card never runs its clock
  const limit = card.timeLimitSeconds ?? CONFIG.lightning.medium
  const start = useStartTime(entry.serial)

  const optionOrder = useMemo(() => entry.shown ?? shuffled((card.options ?? []).map((o) => o.id), `${card.id}:${entry.serial}`), [card, entry])
  const itemOrder = useMemo(() => shuffled((card.orderItems ?? []).map((_, i) => i), `${card.id}:${entry.serial}`), [card, entry])

  const [picked, setPicked] = useState<string | null>(null)
  const [seq, setSeq] = useState<number[]>([])
  const [revealed, setRevealed] = useState(!isRecall)
  const [left, setLeft] = useState(limit)

  useEffect(() => {
    setPicked(null)
    setSeq([])
    setRevealed(!isRecall)
    setLeft(limit)
  }, [entry.serial, isRecall, limit])

  const answered = !!result
  const paused = store.state.paused

  // Lightning countdown: only while on screen, unanswered and not paused.
  useEffect(() => {
    if (!timed || answered || paused) return
    const id = setInterval(() => setLeft((l) => l - 1), 1000)
    return () => clearInterval(id)
  }, [timed, answered, paused, entry.serial])
  useEffect(() => {
    if (timed && !answered && left <= 0) {
      if (store.state.settings.sound) blip('bad')
      store.answer({ outcome: 'timeout', durationMs: Date.now() - start.current, shown: optionOrder })
    }
  }, [left]) // eslint-disable-line react-hooks/exhaustive-deps

  const submit = (confidence: Confidence) => {
    if (answered) return
    let correct = false
    if (isOrder) correct = seq.length === (card.orderItems?.length ?? 0) && seq.every((v, i) => v === i)
    else correct = picked === card.correctOptionId
    if (store.state.settings.sound) blip(correct ? 'good' : 'bad')
    store.answer({ outcome: correct ? 'correct' : 'incorrect', confidence, selectedOptionId: picked ?? undefined, orderAnswer: isOrder ? seq.map((i) => card.orderItems![i]) : undefined, durationMs: Date.now() - start.current, shown: optionOrder })
  }

  const chosen = result?.selectedOptionId ?? picked
  const concept = card.conceptIds.map((k) => store.state.concepts[k]).filter(Boolean)[0]
  const stateLabel = concept ? STATUS_LABEL[concept.status] : null
  const wrong = result && result.outcome !== 'correct'
  const ready = isOrder ? seq.length === (card.orderItems?.length ?? 0) : !!picked

  return (
    <div className="card-body question">
      {lightning && (
        <div className={`timer ${timed && left <= 5 && !answered ? 'low' : ''}`} role="timer" aria-live="off">
          <span>{timerSetting ? (answered ? '⚡ Lightning round' : `⚡ ${preview ? limit : Math.max(left, 0)}s`) : '⚡ Untimed practice'}</span>
          {timed && !answered && (
            <button className="pause-mini" onClick={() => store.pause(true)} aria-label="Pause the timer">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor" aria-hidden><rect x="6" y="4" width="4" height="16" rx="1" /><rect x="14" y="4" width="4" height="16" rx="1" /></svg>
            </button>
          )}
          {timed && !answered && <i style={{ width: `${(Math.max(left, 0) / limit) * 100}%` }} />}
        </div>
      )}
      {card.statements && (
        <ol className="statements">{card.statements.map((s) => <li key={s}>{s}</li>)}</ol>
      )}
      <h2 className="prompt">{card.variant === 'statements' && card.statements ? card.prompt.split('\n').slice(card.prompt.includes('\n') ? 1 : 0).join('\n') || card.prompt : card.prompt}</h2>

      {isRecall && !revealed && !answered && (
        <div className="recall-gate">
          <p>Try to recall the answer in your head first.</p>
          <button className="primary" onClick={() => setRevealed(true)}>I’ve tried, show options</button>
        </div>
      )}

      {revealed && !isOrder && (
        <div className="options" role="radiogroup" aria-label="Answer options">
          {optionOrder.map((id, i) => {
            const o = card.options!.find((x) => x.id === id)!
            const isRight = answered && id === card.correctOptionId
            const isWrongPick = answered && id === chosen && id !== card.correctOptionId
            return (
              <button key={id} role="radio" aria-checked={chosen === id} disabled={answered}
                className={`opt ${chosen === id ? 'picked' : ''} ${isRight ? 'right' : ''} ${isWrongPick ? 'bad' : ''}`}
                onClick={() => setPicked(id)}>
                <b>{'ABCD'[i]}</b><span>{o.text}</span>
              </button>
            )
          })}
        </div>
      )}

      {revealed && isOrder && (
        <div className="order">
          <p className="hint">Tap the steps in the order you would do them.</p>
          <ol className="seq">
            {(answered ? card.orderItems!.map((_, i) => i) : seq).map((i, n) => (
              <li key={n} className={answered ? (result?.orderAnswer?.[n] === card.orderItems![n] ? 'right' : 'bad') : ''}>{card.orderItems![i]}</li>
            ))}
          </ol>
          {!answered && (
            <>
              <div className="options">
                {itemOrder.filter((i) => !seq.includes(i)).map((i) => (
                  <button key={i} className="opt" onClick={() => setSeq((s) => [...s, i])}><span>{card.orderItems![i]}</span></button>
                ))}
              </div>
              {seq.length > 0 && <button className="linkish" onClick={() => setSeq((s) => s.slice(0, -1))}>Undo last</button>}
            </>
          )}
        </div>
      )}

      {revealed && !answered && (
        <div className="confidence" role="group" aria-label="Lock in your answer with your confidence">
          <p className="hint">{ready ? 'Lock in with how sure you are:' : isOrder ? 'Place every step, then choose your confidence.' : 'Pick an option, then choose your confidence.'}</p>
          <div className="row">
            <button disabled={!ready} onClick={() => submit('sure')} className="sure">Sure</button>
            <button disabled={!ready} onClick={() => submit('unsure')} className="unsure">Unsure</button>
            <button disabled={!ready} onClick={() => submit('guessed')} className="guess">Guessed</button>
          </div>
        </div>
      )}

      {answered && (
        <div className={`feedback ${result!.outcome}`} role="status" aria-live="polite">
          <div className="verdict">
            {result!.outcome === 'correct' && (result!.confidence === 'sure' ? '✓ Correct' : `✓ Correct, but you were ${result!.confidence === 'guessed' ? 'guessing' : 'unsure'}`)}
            {result!.outcome === 'incorrect' && '✗ Not quite'}
            {result!.outcome === 'timeout' && '⏱ Time’s up (recorded as a timeout, not a wrong answer)'}
            {result!.outcome === 'skipped' && 'Skipped (not assessed)'}
          </div>
          {isRecall && result!.outcome !== 'skipped' && <p className="hint">Recall: {result!.outcome === 'correct' ? (result!.confidence === 'sure' ? 'remembered' : 'partly remembered') : 'forgotten'}</p>}
          {!isOrder && <p className="answerline">Answer: <b>{card.options!.find((o) => o.id === card.correctOptionId)!.text}</b></p>}
          {isOrder && result!.outcome !== 'correct' && <p className="answerline">Correct order shown by the numbered steps.</p>}
          <p className="text">{card.explanation}</p>
          {wrong && result!.selectedOptionId && card.distractorNotes?.[result!.selectedOptionId] && <p className="text note-wrong">Why that option tempts: {card.distractorNotes[result!.selectedOptionId]}</p>}
          {wrong && card.altExplanation && <div className="note example"><b>Another way to see it:</b> {card.altExplanation}</div>}
          {stateLabel && result!.outcome !== 'skipped' && (
            <p className="hint">This concept is now <b>{stateLabel}</b>.{wrong || result!.confidence !== 'sure' ? ' It will come back in a few cards with a different question.' : ' It will be checked again later, since one answer is not mastery.'}</p>
          )}
        </div>
      )}
    </div>
  )
}

export function CardView({ store, entry, preview = false }: { store: Store; entry: HistoryEntry; preview?: boolean }) {
  const card = content.byId.get(entry.cardId)
  if (!card) return <div className="card-body"><p>This card is no longer available.</p></div>
  const isQ = QUESTION_TYPES.includes(card.type)
  return (
    <>
      <Header card={card} store={store} />
      {isQ ? <div className="scroll scroll-y"><QuestionCard card={card} store={store} entry={entry} preview={preview} /></div> : <TeachCard card={card} store={store} entry={entry} />}
    </>
  )
}
