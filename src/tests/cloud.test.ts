import { afterEach, describe, expect, it, vi } from 'vitest'
import { signIn, signUp, push } from '../sync/cloud'
import { initState } from '../engine/state'

const cfg = { url: 'https://x.supabase.co', anonKey: 'sb_publishable_abcdefghijklmnop' }
const session = { access_token: 'tok', refresh_token: 'r', expires_in: 3600, user: { id: 'u1', email: 'a@b.c', user_metadata: { display_name: 'A' } } }

afterEach(() => { vi.restoreAllMocks(); localStorage.clear() })

describe('cloud client', () => {
  it('never sends the publishable key as a Bearer token and never sends the password anywhere but Auth', async () => {
    const f = vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response(JSON.stringify(session), { status: 200 }))
    await signIn(cfg, 'a@b.c', 'secret123')
    const [url, init] = f.mock.calls[0] as [string, RequestInit]
    expect(url).toBe('https://x.supabase.co/auth/v1/token?grant_type=password')
    expect((init.headers as Record<string, string>).Authorization).toBeUndefined()
    expect((init.headers as Record<string, string>).apikey).toBe(cfg.anonKey)
  })
  it('sign-up without email confirmation returns a session', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response(JSON.stringify(session), { status: 200 }))
    const r = await signUp(cfg, 'a@b.c', 'secret123', 'A')
    expect(r.needsConfirm).toBe(false)
    expect(r.session?.user.id).toBe('u1')
  })
  it('push upserts one row on user_id with the user token and a password-free payload', async () => {
    const f = vi.spyOn(globalThis, 'fetch')
    f.mockResolvedValueOnce(new Response(JSON.stringify(session), { status: 200 }))
    await signIn(cfg, 'a@b.c', 'secret123')
    f.mockResolvedValueOnce(new Response('', { status: 201 }))
    await push(cfg, initState(1))
    const [url, init] = f.mock.calls[1] as [string, RequestInit]
    expect(url).toContain('/rest/v1/user_progress?on_conflict=user_id')
    expect((init.headers as Record<string, string>).Authorization).toBe('Bearer tok')
    const body = JSON.parse(init.body as string)[0]
    expect(body.user_id).toBe('u1')
    expect(JSON.stringify(body)).not.toMatch(/secret123|password/i)
  })
})
