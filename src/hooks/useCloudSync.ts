import { useCallback, useEffect, useRef, useState } from 'react'
import { getConfig, getSession, pull, push } from '../sync/cloud'
import { mergeStates } from '../sync/merge'
import type { Store } from './useStore'

export type SyncStatus = 'off' | 'idle' | 'syncing' | 'ok' | 'error'

/** Pull + merge on start and when the tab regains focus; push (debounced) after changes. Local-first: failures never block learning. */
export function useCloudSync(store: Store, signedIn: boolean) {
  const [status, setStatus] = useState<SyncStatus>(signedIn ? 'idle' : 'off')
  const [error, setError] = useState('')
  const [last, setLast] = useState<number | null>(null)
  const stateRef = useRef(store.state)
  stateRef.current = store.state
  const busy = useRef(false)
  const dirty = useRef(false)

  const sync = useCallback(async () => {
    const cfg = getConfig()
    if (!cfg || !getSession() || busy.current) return
    busy.current = true
    setStatus('syncing')
    try {
      const { state: remote } = await pull(cfg, Date.now())
      let merged = stateRef.current
      if (remote) {
        merged = mergeStates(stateRef.current, remote)
        store.replace({ ...merged, session: stateRef.current.session })
      }
      await push(cfg, merged)
      dirty.current = false
      setStatus('ok')
      setLast(Date.now())
      setError('')
    } catch (e) {
      setStatus('error')
      setError(e instanceof Error ? e.message : 'Sync failed')
    } finally {
      busy.current = false
    }
  }, [store])

  useEffect(() => {
    if (!signedIn) return setStatus('off')
    void sync()
    const onVis = () => document.visibilityState === 'visible' && void sync()
    document.addEventListener('visibilitychange', onVis)
    return () => document.removeEventListener('visibilitychange', onVis)
  }, [signedIn]) // eslint-disable-line react-hooks/exhaustive-deps

  const lastAttempts = useRef(store.state.attempts.length)
  useEffect(() => {
    if (!signedIn) return
    const n = store.state.attempts.length
    if (n === lastAttempts.current) return
    lastAttempts.current = n
    dirty.current = true
    const id = setTimeout(() => void sync(), 5000)
    return () => clearTimeout(id)
  }, [store.state.attempts.length, signedIn, sync])

  return { status, error, last, sync }
}
