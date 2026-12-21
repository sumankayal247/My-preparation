import { createContext, useContext, useState } from 'react'
import type { SyncStatus } from '../hooks/useCloudSync'
import { DEFAULT_URL, getConfig, getSession, looksLikeSupabaseUrl, saveConfig, signIn, signOut, signUp } from '../sync/cloud'
import type { Store } from '../hooks/useStore'

export interface CloudCtl { signedIn: boolean; setSignedIn: (v: boolean) => void; status: SyncStatus; error: string; last: number | null; sync: () => void }

export const CloudContext = createContext<CloudCtl | undefined>(undefined)

export function CloudPanel({ store }: { store: Store }) {
  void store
  const ctl = useContext(CloudContext)
  const cfg = getConfig()
  const session = getSession()
  const [url, setUrl] = useState(cfg?.url ?? DEFAULT_URL)
  const [key, setKey] = useState(cfg?.anonKey ?? '')
  const [email, setEmail] = useState('')
  const [pw, setPw] = useState('')
  const [name, setName] = useState('')
  const [mode, setMode] = useState<'in' | 'up'>('in')
  const [busy, setBusy] = useState(false)
  const [msg, setMsg] = useState('')

  const act = async () => {
    setMsg('')
    if (!looksLikeSupabaseUrl(url)) return setMsg('Enter your Project URL, like https://abcd1234.supabase.co')
    if (key.length < 20) return setMsg('Paste the anon / publishable key (never the service_role key).')
    if (key.includes('service_role')) return setMsg('That looks like a secret key. Use the anon / publishable key only.')
    if (pw.length < 6) return setMsg('Password needs at least 6 characters.')
    const c = { url, anonKey: key }
    saveConfig(c)
    setBusy(true)
    try {
      if (mode === 'up') {
        const r = await signUp(c, email.trim(), pw, name.trim())
        if (r.needsConfirm) setMsg('Account created. Open the confirmation email, then come back and sign in.')
        else ctl?.setSignedIn(true)
      } else {
        await signIn(c, email.trim(), pw)
        ctl?.setSignedIn(true)
      }
      setPw('')
    } catch (e) {
      setMsg(e instanceof Error ? e.message : 'Something went wrong')
    } finally {
      setBusy(false)
    }
  }

  return (
    <section className="block" aria-label="Cloud sync">
      <h2>Cloud sync <small>optional · for phone + laptop</small></h2>
      <p className="hint">Stores only your progress (what is weak, strong, seen and due), your display name and settings. Your password is handled by Supabase Auth and is never stored by this app. Everything still works offline.</p>
      {session ? (
        <div>
          <p>Signed in as <b>{session.user.name || session.user.email}</b> · {ctl?.status === 'syncing' ? 'syncing…' : ctl?.status === 'ok' ? `synced ${ctl.last ? new Date(ctl.last).toLocaleTimeString() : ''}` : ctl?.status === 'error' ? 'sync problem' : 'ready'}</p>
          {ctl?.error && <p role="alert" className="warn">{ctl.error}</p>}
          <div className="row"><button onClick={() => ctl?.sync()}>Sync now</button><button onClick={() => { signOut(); ctl?.setSignedIn(false) }}>Sign out</button></div>
        </div>
      ) : (
        <form onSubmit={(e) => { e.preventDefault(); void act() }}>
          <label className="field">Project URL<input value={url} onChange={(e) => setUrl(e.target.value)} placeholder="https://xxxx.supabase.co" inputMode="url" autoCapitalize="off" /></label>
          <label className="field">Anon / publishable key<input value={key} onChange={(e) => setKey(e.target.value)} placeholder="sb_publishable_…" autoCapitalize="off" /></label>
          {mode === 'up' && <label className="field">Your name<input value={name} onChange={(e) => setName(e.target.value)} autoComplete="nickname" /></label>}
          <label className="field">Email<input type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" required /></label>
          <label className="field">Password<input type="password" value={pw} onChange={(e) => setPw(e.target.value)} autoComplete={mode === 'up' ? 'new-password' : 'current-password'} required /></label>
          {msg && <p role="alert" className="warn">{msg}</p>}
          <div className="row">
            <button className="primary" type="submit" disabled={busy}>{busy ? 'Please wait…' : mode === 'up' ? 'Create account' : 'Sign in'}</button>
            <button type="button" onClick={() => setMode(mode === 'in' ? 'up' : 'in')}>{mode === 'in' ? 'New here? Create account' : 'Have an account? Sign in'}</button>
          </div>
        </form>
      )}
    </section>
  )
}
