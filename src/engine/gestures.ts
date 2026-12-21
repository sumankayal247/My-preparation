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

/**
 * Decide what a finished drag means. A long drag or a quick flick commits; anything else springs back.
 * Guarded cards (unanswered questions) need a longer drag or a firmer flick so a stray touch never skips them.
 */
export function decideSwipe(dx: number, dy: number, dtMs: number, guarded: boolean): Nav {
  if (Math.abs(dy) < Math.abs(dx) * 1.3) return 'none'
  const dist = Math.abs(dy)
  const speed = dist / Math.max(dtMs, 1)
  const far = guarded ? CONFIG.gesture.guardedSwipePx : CONFIG.gesture.swipePx + 20
  const flick = speed > 0.6 && dist > (guarded ? 100 : 40)
  if (dist < far && !flick) return 'none'
  return dy < 0 ? 'next' : 'prev'
}

/**
 * Lock a touch to an axis once the finger has moved enough to tell. Anything not clearly vertical is
 * left to the browser, so horizontal flash-card swipes and diagonal starts are never captured.
 */
export function lockAxis(dx: number, dy: number): 'undecided' | 'vertical' | 'horizontal' {
  const ax = Math.abs(dx)
  const ay = Math.abs(dy)
  if (Math.max(ax, ay) < 12) return 'undecided'
  return ay > ax * 2 ? 'vertical' : 'horizontal'
}
