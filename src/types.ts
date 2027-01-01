// Shared types. Content (data/) and learning state (engine/) are kept separate from UI.

export type SubjectId = 'maths' | 'reasoning' | 'ga' | 'career'
export type PriorityBand = 'very-high' | 'high' | 'medium-high' | 'medium'
export type Confidence = 'sure' | 'unsure' | 'guessed'

/** Teaching cards introduce a concept; question cards test it. */
export type CardType = 'fact' | 'formula' | 'explain' | 'mcq' | 'lightning' | 'recall'
export const TEACHING_TYPES: CardType[] = ['fact', 'formula', 'explain']
export const QUESTION_TYPES: CardType[] = ['mcq', 'lightning', 'recall']

/** Lightweight question variations (all still scored as one objective answer). */
export type Variant = 'standard' | 'spot-error' | 'statements' | 'compare' | 'order' | 'missing-step'

export type SourceType =
  | 'official-pyq' // verified official previous-year question (none shipped: no official key was available)
  | 'published-question' // verified question from a trustworthy published source (none shipped)
  | 'original-practice' // original NTPC-style practice question
  | 'learning-note' // fact / formula / explainer card

/** "verified" = the builder re-derived or checked the answer. It does NOT mean an official PYQ. */
export type Verification = 'verified' | 'needs-review'

export interface Option {
  id: string
  text: string
}

export interface Card {
  id: string
  type: CardType
  variant?: Variant
  subjectId: SubjectId
  topicId: string
  conceptIds: string[]
  learningObjective: string
  difficulty: 1 | 2 | 3
  priorityBand: PriorityBand
  priorityReason: string
  title?: string // hook / headline for teaching cards
  prompt: string // question statement, fact, or misconception hook
  body?: string // plain-language explanation (teaching cards)
  explanation?: string // feedback for questions
  altExplanation?: string // "another angle", shown when the learner was wrong
  formula?: string
  variables?: string[] // formula cards: what each symbol means
  whenToUse?: string
  commonMistake?: string
  workedExample?: string
  mnemonic?: string
  statements?: string[] // statement-based questions
  compare?: { headers: [string, string]; rows: [string, string][] } // explain cards
  options?: Option[]
  correctOptionId?: string
  distractorNotes?: Record<string, string> // why a tempting wrong option is wrong
  orderItems?: string[] // 'order' variant: correct sequence (shuffled on display)
  timeLimitSeconds?: number
  linkedQuestionIds?: string[] // teaching cards -> retrieval checks
  sourceTitle: string
  sourceUrl?: string
  sourceType: SourceType
  verification: Verification
  examYear?: number // only when verified; none are set in the shipped pack
  shift?: string
  eventDate?: string // changing facts: when the event happened
  sourceDate?: string
  lastReviewedAt?: string
  note?: string
}

export interface Subject {
  id: SubjectId
  name: string
  short: string
}

export interface Topic {
  id: string
  subjectId: SubjectId
  name: string
  priorityBand: PriorityBand
  priorityReason: string
  /** Qualitative: quick to learn / easy marks vs needs sustained practice. */
  speed: 'quick' | 'moderate' | 'slow'
  origin: 'revision-pack' | 'added'
  /** Why it is in the app and how it was checked. */
  inclusionNote: string
}

// ---------- learner state ----------

export type ConceptStatus =
  | 'untested'
  | 'introduced'
  | 'not-learned'
  | 'needs-repair'
  | 'improving'
  | 'reliable'
  | 'mastered'

export type Outcome = 'correct' | 'incorrect' | 'timeout' | 'skipped'

export interface Attempt {
  at: number
  cardId: string
  conceptIds: string[]
  topicId: string
  subjectId: SubjectId
  outcome: Outcome
  confidence?: Confidence
  selectedOptionId?: string
  durationMs: number
  sessionId: string
  cardType: CardType
  /** For recall cards: derived from outcome + confidence. */
  recall?: 'remembered' | 'partly' | 'forgotten'
}

export interface CardProgress {
  exposures: number
  attempts: number
  correct: number
  incorrect: number
  guessed: number
  unsure: number
  timeouts: number
  skipped: number
  lastSeenAt?: number
  lastAttemptAt?: number
  /** teaching cards: self-report */
  familiarity?: 'got-it' | 'unsure' | 'test-later'
}

export interface ConceptProgress {
  introduced: boolean
  attempts: number
  correct: number
  incorrect: number
  timeouts: number
  guessedOrUnsureCorrect: number
  repeatedMistakes: number
  /** most recent first-class results, newest last (max 8) */
  recent: ('c' | 'cu' | 'w' | 't')[] // c = confident correct, cu = correct but unsure/guessed
  distinctQuestions: string[]
  /** confident correct answers counted on separate review occasions */
  streak: number
  firstSuccessAt?: number
  lastCountedSuccessAt?: number
  lastSuccessAt?: number
  lastAttemptAt?: number
  nextReviewAt?: number
  step: number // position on the interval ladder
  status: ConceptStatus
  repairReason?: string
}

export interface ScheduledCheck {
  id: string
  conceptId: string
  kind: 'test' | 'reteach'
  /** serve when feed counter >= this */
  dueAtIndex: number
  origin: string // card id or 'repair'
  reason: string
}

export interface Settings {
  examDate: string // yyyy-mm-dd
  checkpointEvery: number // 0 = off
  timerOn: boolean
  reducedMotion: boolean
  sound: boolean
  includeUnverified: boolean
}

export interface SessionStats {
  id: string
  startedAt: number
  cardsSeen: number
  attempted: number
  correct: number
  incorrect: number
  guessed: number
  unsure: number
  timeouts: number
  skipped: number
}

export interface HistoryEntry {
  serial: number
  cardId: string
  /** how it entered the feed, for transparency */
  pool: string
  reason: string
  /** set once the learner answered (so Previous shows a read-only result) */
  result?: { outcome: Outcome; confidence?: Confidence; selectedOptionId?: string; orderAnswer?: string[] }
  /** option order shown (ids), so replay matches */
  shown?: string[]
}

export interface FeedState {
  /** entries served so far (bounded) */
  history: HistoryEntry[]
  lastInjectedAt: number
  /** index into history of the card on screen */
  pos: number
  /** total cards served ever (monotonic); drives "N cards later" scheduling */
  counter: number
  lastCheckpointAt: number
}

export interface AppState {
  version: number
  settings: Settings
  cards: Record<string, CardProgress>
  concepts: Record<string, ConceptProgress>
  attempts: Attempt[]
  scheduled: ScheduledCheck[]
  bookmarks: string[]
  flagged: string[]
  feed: FeedState
  session: SessionStats
  paused: boolean
}

export const SUBJECTS: Subject[] = [
  { id: 'maths', name: 'Mathematics', short: 'Maths' },
  { id: 'reasoning', name: 'General Intelligence & Reasoning', short: 'Reasoning' },
  { id: 'ga', name: 'General Awareness', short: 'GA' },
  { id: 'career', name: 'Career Preparation', short: 'Career' },
]
