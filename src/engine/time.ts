import { DAY } from './config'
export function examAt(examDate: string): number {
  const t = new Date(examDate + 'T09:00:00').getTime()
  return Number.isFinite(t) ? t : Date.now() + 9 * DAY
}
export function daysLeft(examDate: string, now: number): number {
  return Math.max(0, Math.ceil((examAt(examDate) - now) / DAY))
}
/** mulberry32: small seeded RNG so selection and tests are reproducible. */
export type Rng = () => number
export function seeded(seed: number): Rng {
  let a = seed >>> 0
  return () => {
    a = (a + 0x6d2b79f5) >>> 0
    let t = a
    t = Math.imul(t ^ (t >>> 15), t | 1)
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}
export function randInt(rng: Rng, min: number, max: number): number {
  return min + Math.floor(rng() * (max - min + 1))
}
export function hashString(s: string): number {
  let h = 2166136261
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i)
    h = Math.imul(h, 16777619)
  }
  return h >>> 0
}
