import { useMemo, useRef, useState } from 'react'
import { content, CARDS } from '../data'
import { daysLeft } from '../engine/time'
import { STATUS_LABEL } from '../engine/concepts'
import { validateContent } from '../engine/content'
import { repairQueue, sessionSummary, subjectSummary, topicStats, VERDICT_LABEL } from '../engine/stats'
import type { Store } from '../hooks/useStore'
import { exportJson, importJson } from '../storage/persist'
import { SUBJECTS, type SubjectId } from '../types'
import { CloudPanel } from './CloudPanel'

export function Progress({ store, go, onSummary }: { store: Store; go: (s: 'feed') => void; onSummary: () => void }) {
  const now = Date.now()
  const stats = useMemo(() => topicStats(store.state, content, now), [store.state]) // eslint-disable-line react-hooks/exhaustive-deps
  const left = daysLeft(store.state.settings.examDate, now)
  const cardsPerTopic = (id: string) => CARDS.filter((c) => c.topicId === id).length
  const read = Object.values(store.state.cards).filter((c) => c.exposures > 0).length
  return (
    <div className="screen">
      <div className="trow"><h1>Progress</h1><button onClick={onSummary}>Session summary</button></div>
      <p className="lead">{left} day{left === 1 ? '' : 's'} to the exam · {read} of {CARDS.length} cards seen · {store.state.attempts.filter((a) => a.outcome !== 'skipped').length} answers recorded</p>
      <p className="hint">Statuses come only from your answers. Seeing a card is exposure, not mastery, and a topic needs at least 3 answers before it gets any verdict.</p>
      {SUBJECTS.map((sub) => {
        const sum = subjectSummary(stats, sub.id as SubjectId)
        return (
          <section key={sub.id} className="block">
            <div className="trow">
              <h2>{sub.name} <small>{sum.attempts} answers · {sum.untested} topics untested</small></h2>
              <button aria-label={`Practise ${sub.name}`} onClick={() => { store.startFocus({ label: sub.name, conceptIds: [...new Set(sum.topics.flatMap((t) => t.concepts))] }); go('feed') }}>Practise this</button>
            </div>
            <ul className="topics">
              {sum.topics.map((t) => {
                const n = cardsPerTopic(t.topic.id)
                return (
                  <li key={t.topic.id}>
                    <div className="trow">
                      <div>
                        <b>{t.topic.name}</b>
                        <small className="prio">Exam priority: {t.topic.priorityBand.replace('-', ' ')} · {t.topic.speed === 'quick' ? 'quick to score' : t.topic.speed === 'slow' ? 'needs practice' : 'moderate'}{t.topic.origin === 'added' ? ' · added topic' : ''}</small>
                      </div>
                      <span className={`status v-${t.verdict}`}>{n === 0 ? 'Content pending' : VERDICT_LABEL[t.verdict]}</span>
                    </div>
                    {n > 0 && (
                      <div className="evidence">
                        {t.attempts} answer{t.attempts === 1 ? '' : 's'} on {t.distinctQuestions} question{t.distinctQuestions === 1 ? '' : 's'}
                        {t.recentAccuracy !== null && ` · recent ${Math.round(t.recentAccuracy * 100)}%, confidence-adjusted ${Math.round((t.confidenceAdjusted ?? 0) * 100)}%`}
                        {t.weak > 0 && ` · ${t.weak} weak`}{t.due > 0 && ` · ${t.due} due`}{t.strong > 0 && ` · ${t.strong} reliable+`}
                        <button className="linkish" onClick={() => { store.startFocus({ label: t.topic.name, conceptIds: t.concepts }); go('feed') }}>Practise this</button>
                      </div>
                    )}
                    {n === 0 && <div className="evidence">{t.topic.inclusionNote}</div>}
                  </li>
                )
              })}
            </ul>
          </section>
        )
      })}
    </div>
  )
}

export function Repair({ store, go }: { store: Store; go: (s: 'feed') => void }) {
  const [subject, setSubject] = useState<'all' | SubjectId>('all')
  const [kind, setKind] = useState<'all' | 'missed' | 'shaky' | 'due'>('all')
  const now = Date.now()
  const all = useMemo(() => repairQueue(store.state, content, now), [store.state]) // eslint-disable-line react-hooks/exhaustive-deps
  const list = all.filter((r) => (subject === 'all' || r.subjectId === subject) && (kind === 'all' ? r.kind !== 'due' : r.kind === kind))
  const saved = store.state.bookmarks.map((id) => content.byId.get(id)).filter(Boolean)
  return (
    <div className="screen">
      <h1>Repair queue</h1>
      <p className="lead">Topics to fix, with the reason. One leaves the list when you answer it correctly as Sure, or as Unsure twice in a row.</p>
      <div className="filters">
        <select aria-label="Subject filter" value={subject} onChange={(e) => setSubject(e.target.value as 'all' | SubjectId)}>
          <option value="all">All subjects</option>
          {SUBJECTS.map((s) => <option key={s.id} value={s.id}>{s.short}</option>)}
        </select>
        <select aria-label="Reason filter" value={kind} onChange={(e) => setKind(e.target.value as typeof kind)}>
          <option value="all">Needs repair</option><option value="missed">Missed</option><option value="shaky">Guessed / unsure</option><option value="due">Routine review due</option>
        </select>
        <button className="primary" disabled={!list.length} onClick={() => { store.startFocus({ label: 'Repair queue', conceptIds: list.map((l) => l.conceptId), repair: true }); go('feed') }}>Start repair feed ({list.length})</button>
      </div>
      {list.length === 0 && <p className="empty">Nothing to repair right now. Weak spots appear here as you answer in the feed.</p>}
      <ul className="topics">
        {list.map((r) => (
          <li key={r.conceptId}>
            <div className="trow">
              <div><b>{content.topicById.get(r.topicId)?.name}</b><small className="prio">concept {r.conceptId}</small></div>
              <span className={`status k-${r.kind}`}>{r.kind === 'missed' ? STATUS_LABEL[r.status as keyof typeof STATUS_LABEL] : r.kind === 'shaky' ? 'Shaky' : 'Due'}</span>
            </div>
            <div className="evidence">{r.reason} · {r.attempts} attempt{r.attempts === 1 ? '' : 's'}
              <button className="linkish" onClick={() => { store.startFocus({ label: content.topicById.get(r.topicId)?.name ?? r.conceptId, conceptIds: [r.conceptId] }); go('feed') }}>Practise</button>
            </div>
          </li>
        ))}
      </ul>
      {saved.length > 0 && (
        <section className="block"><h2>Saved for later</h2>
          <ul className="topics">{saved.map((c) => <li key={c!.id}><div className="trow"><button className="linkish" onClick={() => { store.openCard(c!.id); go('feed') }}>{c!.title ?? c!.prompt.slice(0, 80)}</button><button className="linkish" onClick={() => store.bookmark(c!.id)}>Remove</button></div></li>)}</ul>
        </section>
      )}
    </div>
  )
}

export function Summary({ store, go }: { store: Store; go: (s: 'feed' | 'repair') => void }) {
  const sum = sessionSummary(store.state, content, Date.now())
  const st = sum.stats
  const mins = Math.max(1, Math.round((Date.now() - st.startedAt) / 60000))
  return (
    <div className="screen">
      <h1>Session summary</h1>
      <p className="lead">Saved. {mins} min · {st.cardsSeen} cards seen. Close the app whenever you like.</p>
      <div className="stats">
        <div><b>{st.attempted}</b><span>answered</span></div><div><b>{st.correct}</b><span>correct</span></div><div><b>{st.incorrect}</b><span>incorrect</span></div>
        <div><b>{st.guessed + st.unsure}</b><span>guessed / unsure</span></div><div><b>{st.timeouts}</b><span>timed out</span></div><div><b>{st.skipped}</b><span>skipped</span></div>
      </div>
      {sum.needs.length > 0 && <p><b>Needs attention:</b> {sum.needs.join(', ')}</p>}
      {sum.better.length > 0 && <p><b>Going well:</b> {sum.better.join(', ')}</p>}
      <p><b>Waiting for you:</b> {sum.repairCount} concept{sum.repairCount === 1 ? '' : 's'} in the repair queue{sum.dueCount ? `, plus ${sum.dueCount} routine review${sum.dueCount === 1 ? '' : 's'} due` : ''}.</p>
      <p className="hint">{sum.repairCount > 0 ? `Suggested next: a short repair feed${sum.firstRepair.length ? ` (${sum.firstRepair.join(', ')})` : ''}, then back to the mixed feed.` : 'Suggested next: keep swiping the mixed feed to find new weak spots.'}</p>
      <div className="row">
        <button className="primary" onClick={() => { store.newSession(); go('feed') }}>Back to the feed</button>
        {sum.repairCount > 0 && <button onClick={() => go('repair')}>Open repair queue</button>}
      </div>
    </div>
  )
}

export function Settings({ store }: { store: Store }) {
  const { settings } = store.state
  const [confirm, setConfirm] = useState(false)
  const [msg, setMsg] = useState('')
  const file = useRef<HTMLInputElement>(null)
  const problems = useMemo(() => validateContent(content), [])
  const incomplete = problems.filter((p) => p.level === 'incomplete').length
  const errors = problems.filter((p) => p.level === 'error').length
  const download = () => {
    const url = URL.createObjectURL(new Blob([exportJson(store.state)], { type: 'application/json' }))
    const a = document.createElement('a')
    a.href = url
    a.download = `ntpc-progress-${new Date().toISOString().slice(0, 10)}.json`
    a.click()
    URL.revokeObjectURL(url)
  }
  const onImport = async (f?: File) => {
    if (!f) return
    const s = importJson(await f.text(), Date.now())
    if (s) (store.replace({ ...s, session: store.state.session }), setMsg('Progress imported.'))
    else setMsg('That file is not a valid progress export.')
  }
  return (
    <div className="screen">
      <h1>Settings</h1>
      <label className="field">Exam date<input type="date" value={settings.examDate} onChange={(e) => e.target.value && store.setSettings({ examDate: e.target.value })} /></label>
      <label className="field">Optional checkpoint every
        <select value={settings.checkpointEvery} onChange={(e) => store.setSettings({ checkpointEvery: Number(e.target.value) })}>
          <option value={0}>Off</option><option value={8}>8 cards</option><option value={12}>12 cards</option><option value={15}>15 cards</option><option value={20}>20 cards</option>
        </select>
      </label>
      <label className="toggle"><input type="checkbox" checked={settings.timerOn} onChange={(e) => store.setSettings({ timerOn: e.target.checked })} /> Timer on Lightning Rounds (off = untimed practice)</label>
      <label className="toggle"><input type="checkbox" checked={settings.reducedMotion} onChange={(e) => store.setSettings({ reducedMotion: e.target.checked })} /> Reduce motion</label>
      <label className="toggle"><input type="checkbox" checked={settings.sound} onChange={(e) => store.setSettings({ sound: e.target.checked })} /> Sound feedback (off by default)</label>
      <label className="toggle"><input type="checkbox" checked={settings.includeUnverified} onChange={(e) => store.setSettings({ includeUnverified: e.target.checked })} /> Include cards marked “needs review” (current affairs from the revision pack)</label>

      <CloudPanel store={store} />

      <section className="block">
        <h2>Your data</h2>
        <div className="row">
          <button onClick={download}>Export progress (JSON)</button>
          <button onClick={() => file.current?.click()}>Import progress</button>
          <input ref={file} type="file" accept="application/json" hidden onChange={(e) => onImport(e.target.files?.[0])} />
        </div>
        {msg && <p role="status" className="hint">{msg}</p>}
        {!confirm ? (
          <button className="danger" onClick={() => setConfirm(true)}>Reset all progress…</button>
        ) : (
          <div className="confirm"><p>This erases every answer, schedule and bookmark on this device. It cannot be undone.</p>
            <div className="row"><button className="danger" onClick={() => { store.resetAll(); setConfirm(false); setMsg('Progress reset.') }}>Yes, erase everything</button><button onClick={() => setConfirm(false)}>Cancel</button></div>
          </div>
        )}
      </section>

      <section className="block">
        <h2>Content pack</h2>
        <p className="hint">{CARDS.length} cards · {content.concepts.length} concepts · {errors} validation errors · {incomplete} taught concepts without a check. All questions are original practice; no official past-paper year or shift is claimed. Current-affairs cards are copied from the revision pack and marked “needs review”. {store.state.flagged.length} card(s) flagged by you.</p>
      </section>
    </div>
  )
}
