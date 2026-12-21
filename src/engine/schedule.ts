// Review scheduling: deliberately simple, predictable, replaceable.
import { CONFIG } from './config'
import { examAt } from './time'

/** Interval (ms) before the next time-based review after `step` separate confident successes. */
export function intervalForStep(step: number, now: number, examDate: string): number {
  const ladder = CONFIG.ladderMs
  const raw = ladder[Math.min(Math.max(step - 1, 0), ladder.length - 1)]
  const remaining = Math.max(0, examAt(examDate) - now)
  const cap = Math.max(CONFIG.minIntervalMs, remaining * CONFIG.maxIntervalShareOfRemaining)
  return Math.max(CONFIG.minIntervalMs, Math.min(raw, cap))
}
