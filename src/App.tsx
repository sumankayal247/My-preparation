import { useEffect, useMemo, useState } from 'react'
import { CloudContext } from './components/CloudPanel'
import { Feed } from './components/Feed'
import { Progress, Repair, Settings, Summary } from './components/Screens'
import { content } from './data'
import { repairQueue } from './engine/stats'
import { useCloudSync } from './hooks/useCloudSync'
import { useStore } from './hooks/useStore'
import { getSession } from './sync/cloud'

export type Screen = 'feed' | 'progress' | 'repair' | 'settings' | 'summary'

export default function App() {
  const store = useStore()
  const [screen, setScreen] = useState<Screen>('feed')
  const [signedIn, setSignedIn] = useState(() => !!getSession())
  const cloud = useCloudSync(store, signedIn)
  const queueSize = useMemo(() => repairQueue(store.state, content, Date.now()).length, [store.state])

  // Pause the clock when the page is hidden so lightning rounds never run unseen.
  // The only thing that can be paused is a running lightning-round timer.
  const timerRunning = useMemo(() => {
    const e = store.state.feed.history[store.state.feed.pos]
    const c = e && content.byId.get(e.cardId)
    return !!c && c.type === 'lightning' && !e.result && store.state.settings.timerOn
  }, [store.state])

  useEffect(() => {
    const onHide = () => document.visibilityState === 'hidden' && timerRunning && !store.state.paused && screen === 'feed' && store.pause(true)
    document.addEventListener('visibilitychange', onHide)
    return () => document.removeEventListener('visibilitychange', onHide)
  })

  useEffect(() => {
    document.documentElement.dataset.motion = store.state.settings.reducedMotion ? 'reduced' : 'full'
  }, [store.state.settings.reducedMotion])

  const P = { fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' } as const
  const icons: Record<Screen, React.ReactNode> = {
    feed: <><rect x="5" y="3" width="14" height="18" rx="3" /><path d="M9 8h6M9 12h6" /></>,
    progress: <><path d="M4 20V10M10 20V4M16 20v-7M22 20H2" /></>,
    repair: <><path d="M14.7 6.3a4 4 0 0 0-5.4 5.4L3 18l3 3 6.3-6.3a4 4 0 0 0 5.4-5.4l-2.6 2.6-2.4-.6-.6-2.4z" /></>,
    settings: <><circle cx="12" cy="12" r="3" /><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M19.1 4.9 17 7M7 17l-2.1 2.1" /></>,
    summary: <></>,
  }
  const nav: { id: Screen; label: string }[] = [
    { id: 'feed', label: 'Feed' }, { id: 'progress', label: 'Progress' }, { id: 'repair', label: 'Repair' }, { id: 'settings', label: 'Settings' },
  ]
  const go = (s: Screen) => {
    if (screen === 'feed' && s !== 'feed' && timerRunning) store.pause(true)
    setScreen(s)
  }

  return (
    <CloudContext.Provider value={{ signedIn, setSignedIn, status: cloud.status, error: cloud.error, last: cloud.last, sync: cloud.sync }}>
      <div className="app" data-screen={screen}>
        <main>
          {screen === 'feed' && <Feed store={store} onExit={() => setScreen('summary')} onNav={(s) => setScreen(s)} queueSize={queueSize} />}
          {screen === 'progress' && <Progress store={store} go={() => (store.pause(false), setScreen('feed'))} onSummary={() => setScreen('summary')} />}
          {screen === 'repair' && <Repair store={store} go={(s) => (s === 'feed' && store.pause(false), setScreen(s))} />}
          {screen === 'settings' && <Settings store={store} />}
          {screen === 'summary' && <Summary store={store} go={(s) => setScreen(s)} />}
        </main>
        {screen !== 'summary' && (
          <nav className="tabs" aria-label="Main">
            {nav.map((n) => (
              <button key={n.id} className={screen === n.id ? 'active' : ''} aria-current={screen === n.id ? 'page' : undefined} onClick={() => (n.id === 'feed' && store.state.paused && screen !== 'feed' ? (store.pause(false), setScreen('feed')) : go(n.id))}>
                <svg aria-hidden width="22" height="22" viewBox="0 0 24 24" {...P}>{icons[n.id]}</svg>{n.label}{n.id === 'repair' && queueSize > 0 && <em>{queueSize}</em>}
              </button>
            ))}
          </nav>
        )}
      </div>
    </CloudContext.Provider>
  )
}
