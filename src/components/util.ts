import { hashString, seeded } from '../engine/time'

export function shuffled<T>(items: T[], seedKey: string): T[] {
  const r = seeded(hashString(seedKey))
  const a = [...items]
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(r() * (i + 1))
    ;[a[i], a[j]] = [a[j], a[i]]
  }
  return a
}

let ctx: AudioContext | undefined
/** Tiny optional feedback tone. Off unless the learner enables sound. */
export function blip(kind: 'good' | 'bad') {
  try {
    ctx ??= new AudioContext()
    const o = ctx.createOscillator()
    const g = ctx.createGain()
    o.frequency.value = kind === 'good' ? 660 : 220
    g.gain.value = 0.04
    o.connect(g).connect(ctx.destination)
    o.start()
    o.stop(ctx.currentTime + 0.12)
  } catch { /* audio unavailable */ }
}
