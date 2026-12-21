# NTPC: Swipe to Master
## Product concept, learning system, and Claude implementation prompt

**Product direction:** Reels-style microlearning for RRB NTPC Graduate CBT-1  
**Target exam date:** 30 December 2026  
**Experience:** One full-screen learning card at a time, vertical swipe navigation, mixed content, adaptive revision  
**Priority:** Learning effectiveness and a usable MVP over elaborate game mechanics

---

# Part 1: The product concept

## 1. What we are building

Build a mobile-first, desktop-friendly microlearning web app that feels familiar to anyone who has used a vertical short-video feed.

The user opens the app and immediately sees one full-screen learning card. They can swipe up or use the keyboard to move to the next card. The feed mixes:

- Important facts and one-line explanations.
- Formula cards with usage guidance and worked examples.
- Multiple-choice questions.
- Timed lightning questions.
- Memory-recall cards that hide the answer until the learner tries.
- Short visual explanations of concepts that are easy to confuse.
- Previous mistakes and questions due for revision.

The user should not need to choose a subject or plan a lesson before starting. The application chooses a useful next card based on what the learner has answered correctly, answered incorrectly, guessed, marked uncertain, or not studied yet.

The central promise is:

> Open the feed. Learn one thing. Swipe. The app quietly figures out what you need next.

This is **not** an RPG with a study feature. It is an adaptive learning feed with light, satisfying interaction.

## 2. Product principles

1. **Learning first:** Every interaction should teach, test, or reinforce something relevant to NTPC.
2. **No setup friction:** The first useful card should appear immediately.
3. **Mixed content:** Avoid long runs of identical MCQs. Interleave facts, formulas, questions, recall and explanations.
4. **Adaptive, not random:** Weak and overdue topics should appear more often.
5. **Exposure is not mastery:** Swiping past or reading a fact cannot count as knowing it.
6. **Honest progress:** Topic strength must be based on evidence and confidence, not inflated percentages.
7. **Continuous feed, healthy control:** The default experience is an endless vertical swipe feed. The learner may keep going without hitting an artificial end, while optional checkpoints, pause controls and progress summaries make it easy to stop. Never use manipulative engagement tricks.
8. **Lightweight:** No backend, accounts, social feed, loot boxes, ads, complex 3D or unnecessary animations.
9. **Trustworthy content:** Never invent exam-year provenance, answers, sources, or current-affairs facts.
10. **Fast to build and use:** The question runner and adaptive feed come before visual decoration.

## 3. Visual and interaction direction

Use a polished hybrid visual style:

- Full-screen vertical cards inspired by short-video apps.
- Modern, clean typography and readable question layouts.
- Dark charcoal/navy base with restrained teal, blue and amber accents.
- Small subject/category labels and clear progress indicators.
- Gentle transitions and subtle motion, not constant movement.
- Simple original SVG/CSS illustrations or lightweight diagrams when they genuinely clarify a concept.
- Responsive on laptop and mobile. On desktop, centre a portrait feed panel with a small progress/context rail; do not stretch a phone card across the entire monitor.

The content must remain the visual focus. No decorative video backgrounds behind text, no noisy particles, no unnecessary sound. Sound is off by default.

### Feed navigation

- Mobile: swipe up for next, swipe down for previous where appropriate.
- Desktop: mouse wheel, up/down arrow keys, PageUp/PageDown and visible navigation controls.
- Always provide visible Next and Previous controls as an accessible alternative to gestures.
- A swipe should not accidentally submit an answer.
- Do not move to the next card while an MCQ answer is awaiting feedback unless the user explicitly chooses to continue.
- Keep the current card stable while an answer is revealed.

## 4. The six content card types

All card types share a consistent frame: type label, subject, topic, content, progress position and a simple way to continue. Each card must be useful on its own.

### A. Fact Drop

Purpose: deliver a small, high-yield piece of factual knowledge.

Structure:
- A clear prompt or memorable fact.
- One short explanation, ideally in plain language.
- Optional visual, date, mnemonic or comparison.
- A small action such as **Got it**, **Unsure**, or **Test me later**.

Important: tapping Got it records only self-reported familiarity, not mastery. Schedule a later recall check.

Example topic: Fundamental Rights, Indian geography, basic science, important institutions.

### B. Formula Flash

Purpose: make formulas understandable and retrievable.

Structure:
- Formula in large readable type.
- What each variable means.
- When to use it and when not to use it.
- One compact worked example.
- A follow-up action: **I know this**, **Need practice**, or **Show me a question**.

Example: Profit percentage = (Profit / Cost Price) × 100. Include a short numerical example and distinguish cost price from selling price.

Formula cards must not become passive formula dumps. Schedule a later formula-recall or application question.

### C. Question Card

Purpose: test understanding with a standard four-option MCQ.

Structure:
- Question statement.
- Four options with clear tap targets.
- Optional diagram/table where required.
- Submit/select feedback.
- Correct answer, explanation and brief why-the-distractor-is-wrong note when useful.
- Confidence input: **Sure**, **Unsure**, **Guessed**.

Record selected option, correctness, response duration and confidence.

### D. Lightning Round

Purpose: practise retrieval speed and decision-making.

Structure:
- One short question.
- A visible countdown, usually 10–20 seconds depending on difficulty.
- Four options where suitable.
- On timeout, mark unanswered, reveal explanation and record the result as a timeout, not a wrong selected option.

Timers must be configurable and never used on a long calculation or a question whose reading time makes the limit unfair. Provide an untimed equivalent for accessibility and learning mode.

### E. Memory Test

Purpose: test whether a previously seen fact, formula or concept can actually be recalled.

Structure:
- Show a prompt with the answer concealed.
- The learner attempts recall mentally or selects an answer.
- Reveal the answer and explanation.
- Ask the learner to rate recall: **Remembered**, **Partly remembered**, **Forgotten**.

Prefer an MCQ recall variant when objective measurement is needed. Self-rating alone must not mark content mastered.

### F. Mini Explain

Purpose: explain a confusing concept in a small, digestible unit.

Structure:
- One question or misconception as the hook.
- A clear explanation in short paragraphs or steps.
- One worked example, timeline, comparison, tiny table or simple diagram.
- One immediate check question or a scheduled recall check.

Examples: Fundamental Rights vs Directive Principles; speed vs velocity; average speed vs arithmetic mean; Lok Sabha vs Rajya Sabha.

## 5. A sample feed sequence

A good stream might look like this:

1. Fact Drop: a high-yield constitutional fact.
2. Question Card: a question about that fact.
3. Formula Flash: percentage formula and example.
4. Lightning Round: profit-and-loss question.
5. Memory Test: a geography fact seen yesterday.
6. Mini Explain: a concept the learner repeatedly confuses.
7. Question Card: a weak reasoning topic.
8. Fact Drop: a new science fact.

This is illustrative, not a fixed sequence. The feed should vary card type while respecting learning priority.

## 5A. The teach-then-test contract (non-negotiable)

Every fact, formula, rule, definition or theory card must be connected to one or more specific concepts and must lead to a later retrieval check. Teaching without later testing is incomplete.

For every teaching card:
- Give it stable `conceptIds` and a concise learning objective.
- Link at least one suitable question or recall item through `linkedQuestionIds`, or mark the concept as needing a question to be authored.
- Schedule the first check after several intervening cards, usually about 4–8 cards later. Do not reveal the answer and test it immediately in the same card unless the card is explicitly a worked-example lesson.
- Use a different question wording, numbers or context from the teaching example so the learner must retrieve the concept, not recognise a repeated answer.
- Continue to schedule later checks at increasing intervals after confident successes.

When the learner answers incorrectly, times out or gets it right only by guessing/low confidence:
1. Record the concept as **Not learned yet** or **Needs repair**, not mastered.
2. Show a clear explanation, worked solution or a second explanation from a different angle.
3. Put the concept into the adaptive repair queue.
4. Re-test it later with a different question after a few other cards.
5. Keep revisiting it until there is reliable evidence of correct, confident retrieval across separate reviews.

When a learner answers correctly and confidently, lower the priority gradually; do not remove the concept after one success. A card view or a self-reported “Got it” is exposure, not proof of learning.

The content model must support this relationship explicitly. A broad subject/topic label alone is not enough: link questions to the exact formula, fact, rule, sub-skill or misconception they test.

---

# Part 2: The adaptive learning system

## 6. What the system tracks

Track performance at **question level** and **topic level**.

For each question/content item, store:
- Stable item ID.
- Subject, topic and exact concept IDs.
- Linked teaching card / follow-up question IDs where applicable.
- Card/content type.
- Number of exposures.
- Number of actual attempts.
- Correct and incorrect attempts.
- Guessed/unsure flags.
- Timeout count.
- Last seen and last attempted timestamps.
- Next review timestamp.
- Consecutive successful retrievals across separate sessions.
- Current learning status.

For each topic, derive:
- Number of distinct questions attempted.
- Recent accuracy, not just lifetime accuracy.
- Confidence-adjusted accuracy.
- Number of guessed/uncertain correct answers.
- Number of repeated mistakes.
- Time since last successful retrieval.
- Coverage: new, sampled or sufficiently tested.
- A simple status: **Untested**, **Needs work**, **Improving**, or **Reliable**.

Do not show a precise mastery percentage when the sample is too small. For example, one correct response should never produce a 100% mastery label.

## 7. Initial feed allocation

Start with a configurable heuristic, not a complicated machine-learning model.

An initial target distribution could be:
- 50% weak topics and recently missed items.
- 25% due or overdue revision.
- 15% new high-priority material.
- 10% wider syllabus exploration and maintenance of stronger topics.

These are initial weights, not fixed guarantees. Adjust the mix based on coverage, session length and the number of available cards.

Within the selected priority group, vary subjects and card types to avoid monotony. For instance, after several Maths cards, insert a short GA or Reasoning card unless a critical repair is overdue.

## 8. Priority calculation

Use an understandable scoring heuristic for choosing the next item. Example factors:

- Repeatedly missed question or weak recent concept performance: very high priority.
- Review due or overdue: high priority.
- Correct but guessed/uncertain: elevated priority.
- Strong exam-relevance signal from the revision reference and trustworthy paper samples: elevated base priority.
- Good score-per-minute / relatively quick-to-learn topic: elevated base priority.
- Untested topic needed for broad syllabus coverage: medium-to-high priority.
- Recently answered correctly with confidence: lower priority, but retain spaced maintenance.
- Recently shown but skipped: lower immediate priority, but do not treat as learned.

A practical initial implementation can calculate a score such as:

`priority = weakness + overdueReview + repeatMistake + uncertainty + newCoverage - recentExposurePenalty`

Use named, configurable weights in one module. Do not scatter magic numbers throughout components.

Avoid showing the exact same question repeatedly in a short sequence. A wrong answer should usually return after several intervening cards, or in a dedicated repair session. Exception: an immediate follow-up may be useful for teaching a calculation step, but do not just repeat the identical MCQ until it is guessed.

## 9. Review scheduling and mastery

Keep the first algorithm simple and testable.

Suggested starting intervals after a successful retrieval:
- First successful recall: later in the same session or next day.
- Second successful recall on a later session: approximately 2 days.
- Third successful recall on a later session: approximately 4 days.
- Consistent success: increase interval, while keeping a maintenance check before the exam.

When the learner is wrong, guesses, marks forgotten, or times out:
- Reset or shorten the interval.
- Put the item/topic into the repair pool.
- Offer a concise explanation.
- Reintroduce it after a few different cards, not immediately as an identical duplicate.

A question should only be labelled **Mastered** after repeated correct retrievals on separate occasions, preferably with confidence and without hints. A fact card that was merely viewed or marked Got it cannot be mastered until a recall check is passed.

Do not over-engineer a formal SM-2 implementation for the MVP. Encapsulate the schedule calculation so it can be upgraded later.

## 10. Skips and confidence

A skipped card means **not assessed**, not correct and not incorrect.

For question cards, record:
- Answered correctly and sure.
- Answered correctly but unsure/guessed.
- Answered incorrectly.
- Timed out.
- Skipped without answering.

For fact/formula cards, record:
- Seen only.
- Self-reported familiar.
- Needs practice.
- Passed a later recall check.

This distinction is essential to prevent the feed from thinking the learner knows material merely because it was displayed.

## 11. Continuous feed, checkpoints and focus protection

The default experience is an **endless vertical feed**, like a Reels-style stream of learning cards. Do not divide the main experience into mandatory 5-, 10- or 15-minute sessions, and do not stop the learner after a fixed number of cards.

- Keep supplying the next useful card as the learner swipes. The feed should feel continuous even when the underlying card pool is finite; select, rotate and revisit content intelligently rather than repeating the same few cards.
- Show a subtle position/progress cue, but do not imply that the user is nearly finished when the feed is designed to continue.
- Add optional checkpoints every so often, such as a compact recap after 10–15 cards. The learner can dismiss it and continue immediately.
- Provide pause, resume, save-and-exit and an optional **Review my mistakes** shortcut.
- A session summary is available when the learner chooses to pause or leave; it must not interrupt the feed automatically.
- No autoplay video, streak guilt, endless notifications, random rewards, punishment for missed days or pressure to keep scrolling.
- Save progress after every meaningful interaction.

The feed is endless by default; the learner controls when to stop. Healthy stopping controls should coexist with, not replace, the continuous-feed experience.

---

# Part 3: Content and exam preparation

## 12. NTPC subject structure

Create a topic taxonomy that can be edited without changing UI code.

### Mathematics
- Number system and simplification
- Percentage
- Ratio and proportion
- Profit, loss and discount
- Average
- Simple and compound interest
- Time and work
- Pipes and cisterns
- Speed, distance and time
- Trains and boats/streams
- Algebra
- Geometry and mensuration
- Data interpretation

### General Intelligence and Reasoning
- Analogy
- Classification
- Number and alphabet series
- Coding-decoding
- Mathematical operations
- Blood relations
- Direction sense
- Ranking and order
- Venn diagrams
- Syllogism
- Statement and conclusion
- Seating arrangement and puzzles
- Non-verbal reasoning

### General Awareness
- Indian history and freedom movement
- Indian and world geography
- Indian constitution and polity
- Economics
- Physics
- Chemistry
- Biology
- Environment
- Static GK
- Art and culture
- Sports
- Awards and honours
- Books and authors
- Important organisations and institutions
- Railways-related general knowledge
- Current affairs with an explicit date range

Keep topic IDs stable. A question can optionally carry subtopic and difficulty tags.

### Priority map from the revision reference (starting point, not a limit)

Before creating the content bank, locate and read the complete file `RRB_NTPC_Graduate_CBT1_High_Probability_Revision.md`. Treat it as the project's persistent high-yield revision reference and preserve its topic priorities when creating the app's topic metadata. Do not rely on a short excerpt or memory of the file.

Use its priorities as an initial guide:

- **Mathematics, very high:** percentages; profit, loss and discount; ratio/proportion; averages; number system, simplification, HCF and LCM.
- **Mathematics, high or recurring:** simple/compound interest; time and work; speed, distance and trains; geometry, mensuration and basic trigonometry; algebra. Also consider other syllabus-aligned, relatively quick-scoring topics such as fractions/decimals, ages, mixtures, partnership, pipes/cisterns, boats/streams and data interpretation when supported by the syllabus or paper trends.
- **Reasoning, very high:** analogy; classification/odd one out; number and letter series; seating/floor arrangements and puzzles.
- **Reasoning, high or recurring:** coding-decoding; syllogism and Venn diagrams; directions; blood relations; ranking/order; mathematical operations. Also consider statement/conclusion, alphabet tests, calendars/clocks and non-verbal reasoning patterns such as mirror images, paper folding and figure series where they are syllabus-aligned and score-efficient.
- **General Awareness:** keep general science and current affairs prominent; also cover polity, modern history/freedom movement, Indian geography, computers, economy, art and culture, sports, awards, books/authors, organisations, environment and railway-related awareness. Current affairs must be date-labelled and verified.

**This is not a closed list, a guaranteed-question list or a reason to omit other topics.** It is a prioritised starting map. Claude must also inspect the applicable official syllabus and trustworthy recent paper samples, identify additional topics that are both likely to be relevant and relatively easy/quick to score, and add them to the content map. Preserve broad syllabus coverage so a topic is not excluded merely because it is absent from this revision file.

Represent priority separately from mastery. A high-yield topic can still be weak for this learner, and a lower-frequency topic can still be an easy mark. The feed should combine: (1) exam relevance/repetition signal, (2) score-efficiency or time-to-learn, (3) the learner's demonstrated weakness, (4) review due status, and (5) syllabus-coverage gaps. Keep these factors explainable and configurable. Do not translate qualitative labels such as “Very high” into fabricated numerical exam probabilities.

If an additional topic is added, record why it was included and its source/verification status. Update the revision reference's priority map as well, so the reasoning is not lost. Do not rewrite or silently discard its existing question bank.

## 13. Question bank integrity

Use local JSON or TypeScript data files. Keep content separate from rendering code.

Every learning item should include:
- `id`
- `subjectId`
- `topicId`
- `conceptIds` (the exact concepts tested or taught)
- `linkedQuestionIds` for teaching cards, or a clear missing-question flag until a check is authored
- `learningObjective`
- `priorityBand` and `priorityReason` (qualitative, not a claimed exam probability)
- `type`
- `difficulty`
- `title` or `prompt`
- `body` or `explanation`
- `options` where applicable
- `correctOptionId` where applicable
- `workedExample` where applicable
- `sourceTitle` and `sourceUrl` when available
- `sourceType`
- `examYear` and `shift` only when verified
- `verificationStatus`
- `lastReviewedAt` for facts that can change

Clearly label content as one of:
- Verified official previous-year question.
- Verified question from a trustworthy published source.
- Original NTPC-style practice question.
- Fact/formula learning card.
- Needs verification.

Never invent a past-paper year, shift, exam provenance or source URL. Never claim that a predicted question is guaranteed to appear. Keep explanations correct, concise and understandable.

Current-affairs cards must include the date of the event and the publication/source date where relevant. Exclude stale or unverified information. Provide a way to review or remove questionable content.

Start with a modest, carefully checked content pack rather than generating hundreds of dubious cards. The data format should make it easy to add and validate more content quickly.

## 14. Exam deadline mode

The campaign is aimed at the exam on 30 December 2026. Make the target date configurable in settings, not hard-coded through the application.

Suggested emphasis:
- Early days: diagnose coverage and build core understanding.
- Middle days: focus on weak topics and mixed retrieval.
- Final 1–2 days: prioritise repair cards, high-yield facts, formulas and timed practice; avoid opening many brand-new low-priority topics.
- Exam day: no guilt, no streaks, no pressure. Provide a compact review mode only if the learner chooses it.

Do not lock a topic because its suggested date has passed. If the user starts late, adapt the feed to the remaining time.

---

# Part 4: Interface and MVP scope

## 15. Screens

### A. Feed (the main screen)

This is the product. It should occupy almost all of the user's attention.

Show:
- One vertical learning card at a time.
- Card type label.
- Subject and topic label.
- Content, question or formula.
- Answer interactions appropriate to the card type.
- Next/previous controls and swipe navigation.
- Subtle session progress.
- Optional bookmark/save-for-later control.

Avoid a complex dashboard before the user has started learning.

### B. Session summary

Show:
- Cards seen and questions attempted.
- Correct, incorrect, guessed, timed out and skipped counts.
- Topics that need more attention.
- Topics that improved.
- Items due for review.
- A concise recommended next session.

### C. Progress / topic map

A compact overview of the three subjects and their topics. Use simple status labels and evidence counts, not fake precision. The learner can tap a topic to start a focused feed.

### D. Repair queue

A focused feed of missed, guessed, uncertain and due cards. Add filters by subject and topic. Let the learner see why an item was scheduled for repair.

### E. Settings

Keep it small:
- Target exam date.
- Optional checkpoint frequency (the main feed remains endless by default).
- Timer on/off for lightning rounds.
- Sound on/off (off by default).
- Reduced motion.
- Reset progress with confirmation.
- Export/import local progress if practical.

## 16. MVP: what must work before visual polish

Build in this order:

**MVP 1: Functional feed**
- Load local card data.
- Render each of the six card types.
- Swipe, keyboard and button navigation.
- Answer questions and reveal explanations.
- Record skips, confidence and timed-out states correctly.

**MVP 2: Adaptive learning**
- Track question and topic performance.
- Build the repair and due-review queue.
- Select the next card using a configurable priority heuristic.
- Interleave card types and subjects.
- Make session summaries accurate.

**MVP 3: Persistence and quality**
- Persist progress locally.
- Resume after reload.
- Validate content data.
- Add tests for scoring, scheduling, selection and persistence.
- Responsive and accessible interaction.

**MVP 4: Visual refinement**
- Polished vertical card transitions.
- Small helpful illustrations.
- Progress micro-animations.
- Optional subtle sound effects, disabled by default.

Do not build a 3D world, RPG map, complex avatar, multiplayer, online ranking, cloud account, chatbot, or content-generation service for this deadline.

## 17. Suggested technical structure

If the project already exists, inspect it and reuse its stack and conventions. Do not replace the framework merely because another one is preferred.

If starting from an empty folder, use:
- React
- Vite
- TypeScript
- CSS modules or the project's existing styling approach
- Local JSON/TypeScript question bank
- LocalStorage for persistence in the first version

Keep modules separated, for example:

- `data/`: subjects, topics and learning items.
- `components/feed/`: card shell and card-type components.
- `components/cards/`: fact, formula, MCQ, lightning, recall and explanation cards.
- `features/adaptive/`: priority scoring, topic analysis and next-item selection.
- `features/review/`: review scheduling and repair queue.
- `features/progress/`: statistics and summaries.
- `lib/storage/`: versioned local persistence.
- `tests/`: unit tests for learning logic.

Use names and folders consistent with the existing repository if one is present. Do not force this exact structure if the project already has a sensible architecture.

## 18. Data model sketch

Illustrative TypeScript types; adapt to the existing codebase:

```ts
type SubjectId = "maths" | "reasoning" | "general-awareness";
type CardType = "fact" | "formula" | "mcq" | "lightning" | "recall" | "explain";
type Confidence = "sure" | "unsure" | "guessed";
type TopicStatus = "untested" | "needs-work" | "improving" | "reliable";
type LearningStatus = "new" | "learning" | "repair" | "familiar" | "mastered";

interface LearningCard {
  id: string;
  subjectId: SubjectId;
  topicId: string;
  type: CardType;
  difficulty: 1 | 2 | 3;
  prompt: string;
  explanation?: string;
  options?: { id: string; text: string }[];
  correctOptionId?: string;
  formula?: string;
  workedExample?: string;
  timeLimitSeconds?: number;
  sourceTitle?: string;
  sourceUrl?: string;
  sourceType: "official-pyq" | "published-question" | "original-practice" | "learning-note";
  examYear?: number;
  shift?: string;
  verificationStatus: "verified" | "needs-review";
  lastReviewedAt?: string;
}

interface ItemProgress {
  cardId: string;
  exposures: number;
  attempts: number;
  correct: number;
  incorrect: number;
  guessed: number;
  unsure: number;
  timeouts: number;
  skipped: number;
  lastSeenAt?: string;
  lastAttemptAt?: string;
  nextReviewAt?: string;
  consecutiveSpacedCorrect: number;
  status: LearningStatus;
}

interface TopicProgress {
  topicId: string;
  attemptedDistinctCards: number;
  recentAccuracy: number | null;
  confidenceAdjustedAccuracy: number | null;
  dueCount: number;
  repeatedMistakes: number;
  status: TopicStatus;
}
```

Do not use these sketch types as a reason to overbuild. Implement only fields needed by the MVP and migrate safely if the model changes.

## 19. Quality and testing requirements

Test at least:
- Swiping does not accidentally submit an MCQ.
- Skipped cards do not count as correct.
- Viewing a fact does not increase mastery.
- A guessed correct answer stays eligible for review.
- Timeout is recorded separately from an incorrect selected answer.
- Wrong answers increase topic/card priority.
- Correct spaced retrieval lowers priority gradually.
- The same card does not repeat excessively in a short run.
- Feed allocation adapts when there are too few cards in one priority group.
- Progress survives refresh and browser restart.
- Malformed or outdated saved data fails safely.
- Session statistics match the stored attempts.
- Current-affairs cards are date-labelled and have source metadata.

Make all interactive controls functional. No decorative buttons that do nothing. Do not claim a full mock is available unless the question bank contains enough verified/clearly labelled questions to support the configured paper.

---

# Part 5: Claude implementation prompt

Copy everything in the prompt below into Claude after opening the project folder.

---

## CLAUDE PROMPT: BUILD NTPC SWIPE TO MASTER

You are a senior frontend engineer, product designer and learning-systems engineer. Your task is to build **NTPC: Swipe to Master**, a polished, adaptive, Reels-style microlearning application for preparing for RRB NTPC Graduate CBT-1.

The target exam date is 30 December 2026.

### Product understanding

This is not a railway RPG, not a conventional quiz dashboard and not a collection of static flashcards.

It is a vertical, swipe-driven learning feed. One card fills the screen at a time. The feed mixes facts, formulas, MCQs, timed questions, recall cards and short explanations. The app observes the learner's answers and confidence, identifies weak topics, and deliberately serves more useful material from those topics until performance improves.

The learner should be able to open the app and begin learning within seconds. The app chooses what to show next. The user can still choose a subject or topic when desired.

The key distinction: **the visual interaction borrows from Reels, but the learning behaviour must be closer to a well-designed adaptive revision system.** Do not copy addictive social-media mechanics.

### Before coding

1. Inspect the existing repository, package manager, framework, scripts, dependencies, file structure and design conventions.
2. Identify what already works and preserve it.
3. Do not rewrite or reformat unrelated files.
4. Do not install large dependencies unless they solve a real MVP need.
5. If the project is empty, use React + Vite + TypeScript.
6. Keep the app local-first. No backend, authentication, cloud database, external AI API or online dependency is required for the MVP.
7. Locate and read the complete `RRB_NTPC_Graduate_CBT1_High_Probability_Revision.md` file before building the topic bank. It is a persistent high-yield reference, not a complete topic allowlist. If it is missing, say so clearly and do not pretend to have read it. Also verify the applicable official syllabus and add other relevant, score-efficient topics rather than limiting the app to that file.

### Build the main feed first

The main screen is a full-screen vertical feed with six card types:

1. **Fact Drop:** one high-yield fact with a brief plain-language explanation and a way to mark familiarity. A viewed fact is not mastered.
2. **Formula Flash:** a formula, variable explanation, when to use it and a small worked example. Schedule a later recall/application check.
3. **Question Card:** an MCQ with four options, answer feedback, correct answer, explanation and confidence choice.
4. **Lightning Round:** a short timed question with a fair configurable time limit. Record timeout separately from a wrong answer.
5. **Memory Test:** hide a previously seen answer and test recall. Reveal the answer after the learner tries and record the recall result.
6. **Mini Explain:** a compact explanation of a confusing topic, followed by a check question or later recall.

Each card must clearly show its subject and topic. Keep the card readable, visually attractive and responsive. Show one full-screen card at a time in a continuous, endless vertical feed, not a conventional long-page list or a finite lesson playlist. In addition to the six main formats, use lightweight variations when they improve learning: compare-two-concepts, spot-the-error, arrange-in-order, match-the-pairs, statement-based questions and visual/non-verbal pattern questions. Keep the core implementation simple; do not build a complicated card framework just to support novelty.

### Feed interactions

Support:
- Mobile vertical touch swipe.
- Desktop mouse wheel and up/down arrow keys.
- Visible Previous and Next controls.
- A subtle progress/position indicator that does not imply a fixed endpoint.
- Pause/resume.
- Bookmark/save for later if it is quick to implement.

A swipe must never accidentally select an answer. Use a reasonable gesture threshold and distinguish vertical card navigation from taps and horizontal movements. Do not navigate away from an unanswered MCQ due to a small accidental touch. After answering, show feedback and explanation before enabling a clear Continue action.

For accessibility, navigation must work without gestures. Respect reduced-motion preferences.

### Adaptive engine: core product requirement

Implement this as separate, testable logic, not ad-hoc conditions inside React components.

Track per card:
- Exposures and actual attempts.
- Correct and incorrect attempts.
- Confidence: sure, unsure or guessed.
- Timeouts and skips.
- Last seen and attempt dates.
- Next review date.
- Consecutive correct retrievals across separate sessions.
- Learning status.

Track per topic:
- Distinct cards attempted.
- Recent accuracy.
- Confidence-adjusted performance.
- Due review count.
- Repeated mistakes.
- Coverage and topic status.

Use statuses: Untested, Not learned yet, Needs repair, Improving, Reliable and Mastered. Avoid precise mastery percentages for small samples.

Initial feed mix can start around:
- 50% weak concepts, wrong answers and repair items.
- 25% due/overdue spaced revision.
- 15% new high-priority learning.
- 10% syllabus exploration and maintenance of stronger topics.

These are starting weights, not fixed rules. Make them configurable and adapt when there are insufficient items in a group. Never let the feed become trapped in only the topics already seen: reserve capacity for untested areas and the wider official syllabus. Vary subjects, difficulty and card types to keep the stream useful rather than repetitive.

Use an explainable priority score with named weights for:
- Wrong answers and repeated mistakes.
- Weak recent topic performance.
- Due and overdue review.
- Correct but guessed/uncertain responses.
- Untested/new topic coverage.
- Recent exposure penalty.

Do not show an identical card again and again in a short run. A missed concept should generally return after several other cards using a different item or question form. Keep a teach-to-test relationship: every fact/formula/theory card must map to a later question or active-recall card, normally after about 4–8 intervening cards. Wrong, timed-out, guessed or uncertain results must mark the underlying concept as not yet learned, trigger a helpful explanation/re-teach and schedule another different question later. Keep revisiting the concept until confident retrieval is reliable across separate reviews.

### Memory and review rules

- A skipped card is unassessed, not correct.
- Merely viewing a fact/formula is exposure, not mastery.
- A correct guessed/uncertain answer remains eligible for review.
- A wrong answer returns to the repair pool.
- A timeout is recorded independently.
- Correct recall should reduce priority gradually, not immediately remove a topic from the feed.
- A card can become Mastered only after repeated successful retrievals across separate sessions, without hints.

Start with a simple interval schedule that is easy to understand and unit-test. For example, schedule successful recalls progressively further apart and bring failed/uncertain items back sooner. Keep the schedule in a dedicated module so it can be tuned later. Do not spend time implementing a complicated research-grade algorithm.

### Continuous feed and optional checkpoints

The default is an endless vertical swipe feed. Do not impose a fixed card count, mandatory session length or forced end screen. Keep fetching/selecting the next useful card as the learner continues. Use an optional compact checkpoint every 10–15 cards with a small recap and controls to continue, pause or review mistakes. A full summary should appear only when the learner chooses to pause or leave.

Do not use endless-scroll pressure, streak loss, punishment, autoplay, notifications, random rewards or manipulative engagement tricks. Make stopping and returning easy without breaking the continuous-feed experience. Persist every meaningful interaction.

### NTPC content structure and priority reference

Before creating or expanding the question bank, find and read the complete `RRB_NTPC_Graduate_CBT1_High_Probability_Revision.md` file. It is a persistent priority guide, not an exhaustive list. Preserve the high-yield topics already documented there, and extend the content bank with other official-syllabus topics that are likely to be tested or offer good score-per-minute value. Do not limit the app to the topics listed in the file.

Use these broad emphasis signals from that reference:
- Maths: prioritise percentage, profit/loss/discount, ratio/proportion, average, number system/HCF/LCM/simplification; also cover interest, time/work, speed/distance/trains, geometry/mensuration/trigonometry and algebra. Consider quick-scoring syllabus topics such as fractions, ages, mixtures, pipes/cisterns, boats/streams and data interpretation.
- Reasoning: prioritise analogy, classification, number/letter series, seating/floor puzzles; also cover coding-decoding, syllogism/Venn, direction, blood relation, ranking and mathematical operations. Extend into statement/conclusion, calendar/clock and non-verbal reasoning where relevant.
- GA: keep current affairs and general science prominent, while maintaining polity, history, geography, computers, economy, art/culture, sports, awards, organisations, environment and railway GK.

Do not convert priority labels into precise probabilities or promises. Re-check factual/current-affairs items and use source/date metadata. Keep a coverage matrix so the wider syllabus is not forgotten.

Include three top-level subjects:

**Mathematics:** number system, simplification, percentage, ratio/proportion, profit/loss/discount, average, interest, time/work, pipes/cisterns, speed/distance/time, trains, algebra, geometry/mensuration, data interpretation.

**Reasoning:** analogy, classification, number/alphabet series, coding-decoding, mathematical operations, blood relations, direction, ranking, Venn diagrams, syllogism, statement/conclusion, seating arrangement/puzzles, non-verbal reasoning.

**General Awareness:** history, freedom movement, geography, constitution/polity, economics, physics, chemistry, biology, environment, static GK, art/culture, sports, awards, books/authors, organisations, railway GK and date-labelled current affairs.

Store content separately from components in structured local JSON or TypeScript. Use stable IDs and topic IDs.

Every item should include its type, subject, topic, exact concept IDs, learning objective, difficulty, prompt/content, explanation, options/correct answer when applicable, linked follow-up question IDs for teaching cards, qualitative priority band/reason, source metadata, verification status and date metadata for changing facts.

Clearly distinguish verified official previous-year questions, questions from published sources, original NTPC-style practice and learning-note cards. Never invent year/shift provenance or source URLs. Do not label speculative predictions as guaranteed questions. Exclude unverified current affairs or mark them clearly for review.

Start with a small, dependable content pack and make adding more data straightforward. Do not fabricate hundreds of questions just to make the feed appear full. Validate the question bank at startup or in tests, and handle incomplete content gracefully.

### Required screens

1. **Feed:** primary experience; open directly into a useful card.
2. **Session Summary:** an optional summary shown when the learner pauses or exits, with performance, mistakes and next recommendation. It must not interrupt the endless feed.
3. **Progress:** subject/topic overview with honest status labels and sample counts.
4. **Repair Queue:** missed, guessed, uncertain and due items, with subject/topic filters.
5. **Settings:** target date, optional checkpoint frequency, timer preference, reduced motion, sound (off by default), reset with confirmation.

Keep navigation compact. Do not create a large dashboard that delays learning.

### Design requirements

Use a polished hybrid visual style:
- Short-video vertical card layout.
- Modern dark interface, charcoal/navy base, restrained teal/blue/amber accents.
- Readable typography and generous spacing.
- Smooth but restrained transitions.
- Lightweight SVG/CSS illustrations only when they clarify learning.
- Portrait feed panel centred on desktop with supporting progress information kept secondary.
- Mobile-first layout and accessible touch targets.
- No video backgrounds, heavy 3D, noisy visual effects or constant animations.

### Persistence

Use versioned local persistence. Save after every meaningful interaction. Restore the active session safely after reload. Handle malformed, stale or incompatible data without crashing. Add a confirmed reset. If practical, implement export/import of progress as JSON, but do not delay the core feed to build it.

### Testing

Write tests for the learning engine and important user flows:
- Skip does not count as correct.
- Viewed fact does not count as mastered.
- Guessed correct answer remains due for review.
- Wrong answer raises priority.
- Timed-out question is distinct from wrong selected answer.
- Correct spaced recall lowers priority gradually.
- Selection does not repeat the same item excessively.
- Feed falls back gracefully if one pool is empty.
- Progress survives refresh.
- Session results match recorded events.
- Gestures do not submit MCQ answers accidentally.

All buttons must work. No fake UI controls or placeholder interactions.

### Development order

**Phase 1:** functional endless vertical card feed, six core card types plus a small set of question variations, navigation, MCQ feedback and local sample data.

**Phase 2:** answer history, confidence tracking, adaptive prioritisation, review scheduling and repair queue.

**Phase 3:** persistence, session summaries, topic progress and responsive/accessibility QA.

**Phase 4:** visual polish, small illustrations and optional subtle effects.

Do not start with decoration. A functional adaptive feed is the product.

### Working style

Make the smallest complete implementation that fits the existing repository. Preserve current conventions and unrelated code. Do not make backend changes. Do not invent API assumptions. Do not silently remove existing functionality. If a necessary requirement is unclear, inspect the repository and make a conservative frontend-only decision where possible.

When finished:
1. Run the available build, lint and test commands.
2. Fix errors introduced by your changes.
3. Report what is implemented and what remains incomplete.
4. Explain how to run the app.
5. Identify the question-bank limitations honestly.

**Success criterion:** The user opens the app, immediately sees one useful NTPC learning card, swipes through a continuous varied feed without a forced endpoint, receives accurate explanations, and later gets tested on every fact/formula/theory they were taught. Wrong, timed-out or guessed answers cause the underlying concepts to be re-taught and revisited with different questions. The feed becomes more relevant as it learns weak areas while still adding other easy-scoring and syllabus-relevant topics. The product should feel fluid and enjoyable without sacrificing actual retention or wasting preparation time.

---

# Final product test

Before calling the MVP complete, manually test this example:

1. The user sees a Percentage MCQ and answers incorrectly.
2. The app explains the solution and records the confidence/result.
3. The user continues through several different subjects and card types.
4. The adaptive engine raises Percentage priority and schedules the missed concept for repair.
5. A later card tests the same underlying skill using a different question, not an immediate duplicate.
6. The user answers correctly but marks Unsure. It remains in the review pool.
7. In a later session the user answers a related question correctly and confidently.
8. Topic status improves only after enough distinct evidence.
9. Reloading the browser preserves the attempt history, review schedule and current progress.

If this flow works reliably, the core product is working. Add more content and visual polish only after this foundation is sound.
