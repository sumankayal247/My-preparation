// All tunable numbers for the learning engine live here (named, no magic numbers elsewhere).
export const MIN = 60_000
export const HOUR = 60 * MIN
export const DAY = 24 * HOUR

export const CONFIG = {
  /** Initial feed allocation (percent). Adapted by effectiveWeights(). */
  pools: { weak: 50, due: 25, new: 15, explore: 10 },

  /** Cards between a teaching card and its first retrieval check. */
  firstCheckGap: { min: 4, max: 8 },
  testLaterGap: 4, // "Test me later" / unsure
  repairGap: { min: 5, max: 7 }, // wrong / timeout -> different question
  reteachGap: { min: 2, max: 3 }, // wrong -> re-teach from another angle first
  shakyGap: { min: 8, max: 10 }, // correct but guessed/unsure -> early review
  firstSuccessInFeedGap: { min: 13, max: 16 }, // one more check inside the same sitting

  /** Time-based ladder after confident successes on separate review occasions. */
  ladderMs: [15 * MIN, 1 * DAY, 2 * DAY, 4 * DAY, 7 * DAY],
  /** Share of the remaining preparation time an interval may use (keeps checks before the exam). */
  maxIntervalShareOfRemaining: 0.4,
  minIntervalMs: 10 * MIN,

  /** Two confident successes count as separate reviews only if this far apart. */
  separateReviewGapMs: 10 * MIN,
  reliableStreak: 2,
  masteredStreak: 4,
  masteredMinSpanMs: 20 * HOUR,
  minDistinctQuestionsForReliable: 2,

  /** Do not re-serve a card inside this many served cards (relaxed only if nothing else exists). */
  recentCardWindow: 14,
  recentWindowFallbacks: [8, 4, 1],
  maxConsecutiveSameSubject: 2,

  /** Topic status needs at least this many attempts before any verdict. */
  minAttemptsForTopicVerdict: 3,

  checkpointDefault: 12,
  historyLimit: 150,
  attemptLimit: 4000,

  /** New material: score penalty per concept already introduced in the same topic (keeps coverage broad). */
  topicSpreadPenalty: 3,

  /** Focused practice: how often a missed question may return, and the penalty per earlier showing of an unanswered card. */
  focusMissedShare: 0.2,
  focusSeenPenalty: 20,

  /** Lightning rounds. */
  lightning: { easy: 12, medium: 15, hard: 20 } as Record<string, number>,

  /** Gesture tuning. */
  gesture: { swipePx: 70, guardedSwipePx: 150, slopPx: 10, wheelPx: 70, wheelCooldownMs: 650 },

  /** Opening card for a brand-new learner (the acceptance-test loop starts with Percentage). */
  openingCardId: 'pct-formula',
}

/** Named, configurable priority weights. Priority = how urgently the LEARNER needs a concept. */
export const PRIORITY_WEIGHTS = {
  recentWrong: 28, // per recent wrong/timeout (max 3 counted)
  repeatedMistake: 10, // per repeated mistake (max 3)
  shaky: 12, // last answer correct but guessed/unsure
  overduePerDay: 6, // per day overdue (cap below)
  overdueCap: 24,
  dueNow: 14,
  untestedCoverage: 14,
  notYetAttempted: 6, // introduced but never tested
  examBand: { 'very-high': 12, high: 8, 'medium-high': 5, medium: 2 } as Record<string, number>,
  quickScoring: 4, // good score-per-minute
  reliablePenalty: -18,
  masteredPenalty: -30,
  recentExposurePenalty: 40, // scaled down as cards pass
  sameSubjectPenalty: 8,
  sameTopicPenalty: 10,
  sameTypePenalty: 5,
  daysLeftNewBoost: 1, // multiplier hook for deadline mode (see weights)
}
