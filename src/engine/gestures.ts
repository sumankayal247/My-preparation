import { CONFIG } from './config'

export type Nav = 'next' | 'prev' | 'none'

/** Classify a finished touch/pointer drag. Guarded = an unanswered question (needs a deliberate swipe). */
export function classifySwipe(dx: number, dy: number, guarded: boolean): Nav {
  const need = guarded ? CONFIG.gesture.guardedSwipePx : CONFIG.gesture.swipePx
  if (Math.abs(dy) < need) return 'none'
  if (Math.abs(dy) < Math.abs(dx) * 1.5) return 'none' // mostly horizontal
  return dy < 0 ? 'next' : 'prev'
}

/** A drag larger than the slop is a gesture, so the click that follows must be ignored. */
export function isDrag(dx: number, dy: number): boolean {
  return Math.hypot(dx, dy) > CONFIG.gesture.slopPx
}

/** Accumulates wheel deltas; fires once per deliberate scroll, with a cooldown. */
export function makeWheel() {
  let acc = 0
  let lockedUntil = 0
  return (deltaY: number, now: number, guarded: boolean): Nav => {
    if (now < lockedUntil) return 'none'
    acc += deltaY
    const need = guarded ? CONFIG.gesture.wheelPx * 2 : CONFIG.gesture.wheelPx
    if (Math.abs(acc) < need) return 'none'
    const nav: Nav = acc > 0 ? 'next' : 'prev'
    acc = 0
    lockedUntil = now + CONFIG.gesture.wheelCooldownMs
    return nav
  }
}
